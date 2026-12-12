#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <initializer_list>
#include <numbers>

namespace knight {
using Color = uint32_t;
constexpr Color rgb(Color c) { return 0xff000000 | (c >> 16) | (c & 0xff00) | ((c & 255) << 16); }
constexpr Color INK = rgb(0x202039), DARK = rgb(0x414362), STEEL = rgb(0x7686a0), ICE = rgb(0xb6cddb),
                MILK = rgb(0xfff9e6), RED = rgb(0xc33749), WINE = rgb(0x772941), GOLD = rgb(0xefab52);
constexpr double pi = std::numbers::pi;
struct P {
    double x, y;
    P operator+(P v) const { return {x + v.x, y + v.y}; }
    P operator-(P v) const { return {x - v.x, y - v.y}; }
    P operator*(double f) const { return {x * f, y * f}; }
    P round() const { return {std::round(x), std::round(y)}; }
};
constexpr P BASE{96, 86};
inline double smooth(double a, double b, double t) {
    t = std::clamp((t - a) / (b - a), 0., 1.);
    return t * t * (3 - 2 * t);
}

// One transparent RGBA frame. All coordinates are in the original 160x96 sprite space.
struct Frame {
    Color *pixels;
    P origin{}, ex{1, 0}, ey{0, 1};
    void transform(P at, double angle = 0, P scale = {1, 1}) {
        origin = at;
        ex = {cos(angle) * scale.x, sin(angle) * scale.x};
        ey = {-sin(angle) * scale.y, cos(angle) * scale.y};
    }
    P map(P p) const { return origin + ex * p.x + ey * p.y; }
    void span(int y, int left, int right, Color color) {
        if (unsigned(y) >= 96)
            return;
        left = std::max(0, left);
        right = std::min(160, right);
        if (left < right)
            std::fill(pixels + y * 160 + left, pixels + y * 160 + right, color);
    }
    void stroke(P a, P b, Color color, double width) {
        P delta = b - a;
        int n = std::max(1, int(ceil(std::max(fabs(delta.x), fabs(delta.y)))));
        for (int i = 0; i <= n; i++) {
            P p = a + delta * (double(i) / n);
            int x = int(round(p.x - width / 2)), y = int(round(p.y - width / 2));
            for (int j = 0; j < width; j++)
                span(y + j, x, x + int(width), color);
        }
    }
    void line(P a, P b, Color c, int w) { stroke(map(a), map(b), c, w); }
    // Even-odd scan conversion handles the concave cape and crest without triangulation.
    void polygon(Color color, P *v, int n, bool edge = false) {
        double low = 96, high = 0;
        for (int i = 0; i < n; i++) {
            v[i] = map(v[i]);
            low = std::min(low, v[i].y);
            high = std::max(high, v[i].y);
        }
        for (int y = int(floor(low)); y < high; y++) {
            double hits[50], at = y + 0.5;
            int count = 0;
            for (int i = 0, j = n - 1; i < n; j = i++) {
                P a = v[j], b = v[i];
                if ((a.y > at) != (b.y > at))
                    hits[count++] = a.x + (at - a.y) * (b.x - a.x) / (b.y - a.y);
            }
            std::sort(hits, hits + count);
            for (int i = 1; i < count; i += 2)
                span(y, int(round(hits[i - 1])), int(round(hits[i])), color);
        }
        if (edge)
            for (int i = 0; i < n; i++)
                stroke(v[i], v[(i + 1) % n], INK, 2);
    }
    void shape(Color c, std::initializer_list<int> xy, bool edge = false) {
        P v[50];
        int n = 0;
        if (xy.size() > 100 || xy.size() % 2)
            return;
        for (auto p = xy.begin(); p != xy.end(); p += 2)
            v[n++] = P(p[0], p[1]);
        polygon(c, v, n, edge);
    }
    void rect(int x, int y, int w, int h, Color c) { shape(c, {x, y, x + w, y, x + w, y + h, x, y + h}); }
    void oval(P at, P r, Color c) {
        for (int y = -int(r.y); y < r.y; y++) {
            double t = (y + 0.5) / r.y;
            int w = int(round(r.x * sqrt(1 - t * t)));
            if (ey.x == 0)
                span(int(origin.y + at.y) + y, int(origin.x + at.x) - w, int(origin.x + at.x) + w, c);
            else
                rect(int(at.x) - w, int(at.y) + y, w * 2, 1, c);
        }
    }
    void leg(int x, double phase, bool near, bool running, double rear) {
        int dx = running ? int(round(7 * sin(phase))) : 0;
        int up = running ? int(round(5 * std::max(0., cos(phase)))) : 0;
        int knee = x < 0 ? -3 : 4;
        if (x < 0) {
            knee -= int(round(5 * rear));
            up += int(round((near ? 10 : 6) * rear));
            dx += int(round(4 * rear));
        }
        transform(BASE + P(x, 0));
        int joint = -12 - int(round(up * 0.6));
        shape(near ? ICE : STEEL,
              {-5, -23, 5, -23, knee + 3, joint, dx + 2, -3 - up, dx - 4, -3 - up, knee - 3, joint}, true);
        if (near)
            shape(MILK, {-4, -22, 1, -21, knee + 1, joint, dx, -5 - up, dx - 3, -5 - up, knee - 2, joint});
        transform(BASE + P(x + dx, -up));
        shape(INK, {-5, -5, 3, -5, 3, 0, -7, 0, -7, -2});
        rect(-4, -5, 6, 2, near ? GOLD : DARK);
    }
    void horse(int bob, int flow, int nod) {
        transform(BASE + P(0, bob));
        // Wind-swept tail and blanket.
        shape(ICE, {15, -31,        27, -33,       34, -29,        41, -16 + flow, 48, -14 + flow,
                    41, -11 + flow, 45, -8 + flow, 33, -10 + flow, 27, -16,        23, -24},
              true);
        shape(MILK, {22, -31, 28, -31, 33, -27, 40, -16 + flow, 35, -18 + flow, 29, -25});
        shape(STEEL, {-24, -31, -15, -36, 15, -35, 23, -30, 25, -21, 21, -15, 10, -13, -14, -13, -22, -17},
              true);
        shape(ICE, {-22, -31, -10, -34, 15, -34, 22, -29, 23, -21, 18, -17, -13, -16, -21, -20});
        shape(MILK, {11, -33, 17, -32, 21, -28, 21, -22, 17, -20, 9, -22});
        shape(WINE, {-13, -35, 16, -35, 13, -17, 3, -12, -11, -18}, true);
        shape(GOLD, {-10, -21, 3, -16, 13, -21, 13, -18, 3, -13, -10, -18});
        shape(RED, {-9, -33, 14, -33, 11, -23, 3, -19, -9, -23});
        // Arched neck, silver face plate, brow and muzzle.
        transform(BASE + P(0, bob + nod));
        shape(ICE, {-30, -45, -23, -49, -15, -45, -11, -34, -14, -22, -22, -16, -27, -24, -26, -35}, true);
        shape(MILK, {-25, -46, -19, -45, -15, -39, -16, -32, -20, -35, -20, -26, -24, -29});
        shape(STEEL, {-30, -45, -25, -50, -17, -47, -10, -36, -16, -39, -14, -34, -22, -42, -27, -40});
        shape(MILK, {-39, -31, -37, -40, -32, -45, -32, -53, -26, -47, -21, -51,
                     -23, -42, -27, -35, -30, -33, -34, -26, -40, -26, -42, -29},
              true);
        shape(ICE, {-39, -37, -35, -45, -26, -47, -23, -42, -29, -37, -32, -39, -38, -33}, true);
        shape(MILK, {-36, -41, -32, -45, -26, -45, -33, -42, -38, -36});
        shape(INK, {-35, -38, -30, -37, -32, -34, -35, -35});
        shape(STEEL, {-41, -31, -35, -31, -33, -29, -35, -27, -40, -27});
        rect(-40, -30, 2, 2, INK);
        line(P(-36, -31), P(-26, -42), WINE, 2);
        line(P(-34, -30), P(-9, -34), INK, 2);
        oval(P(-28, -40), P(3, 3), INK);
        oval(P(-28, -40), P(2, 2), GOLD);
    }
    void rider(int flow) {
        shape(WINE,
              {3, -51, 16, -48, 26, -42, 37, -40 + flow, 32, -36 + flow, 40, -32 + flow, 22, -30, 10, -34},
              true);
        shape(RED, {8, -48, 16, -46, 26, -40, 34, -39 + flow, 27, -37, 31, -35, 21, -36});
        shape(STEEL, {-10, -48, 9, -48, 8, -33, 0, -28, -11, -32}, true);
        shape(ICE, {-9, -45, 2, -42, -2, -35, -8, -36});
        shape(INK, {-6, -33, 6, -33, 3, -26, -3, -21, -3, -16, -13, -16, -13, -20, -9, -22, -10, -29});
        shape(STEEL, {-6, -32, 3, -31, -2, -26, -8, -25});
        rect(-9, -24, 6, 4, ICE);
        rect(-10, -20, 6, 2, GOLD);
        // Long white crest with a delayed tip.
        shape(ICE, {-4, -65,        -3, -73,        3,  -79,        13, -80,        20, -77,
                    30, -69 + flow, 40, -69 + flow, 36, -65 + flow, 42, -63 + flow, 28, -60 + flow,
                    18, -62,        10, -69,        4,  -70,        2,  -64},
              true);
        shape(MILK, {-2, -72,        4,  -78,        13, -79, 20, -75, 28, -69 + flow,
                     37, -68 + flow, 28, -66 + flow, 17, -71, 11, -75, 4,  -74});
        shape(STEEL, {7, -72, 14, -71, 24, -65, 34, -64 + flow, 27, -62 + flow, 19, -64});
        shape(GOLD, {-5, -71, 4, -71, 3, -64, -4, -64}, true);
        // Round great helm, dark visor, gold rim and cheek vents.
        shape(STEEL,
              {-14, -58, -12, -64, -6, -68, 4, -68, 11, -63, 13, -56, 10, -47, 2, -43, -11, -45, -15, -49},
              true);
        shape(ICE, {-13, -59, -10, -64, -5, -67, 3, -67, 8, -63, 8, -58, 4, -53, -9, -53});
        shape(MILK, {-12, -60, -8, -65, -2, -66, 1, -65, -3, -63, -5, -58});
        shape(INK, {-17, -59, -7, -58, 7, -60, 4, -52, -14, -51});
        shape(GOLD, {-16, -60, -7, -59, 7, -61, 6, -59, -7, -57, -16, -58});
        shape(rgb(0xff7053), {-13, -56, -6, -55, -8, -53, -13, -54});
        shape(ICE, {-15, -52, -6, -53, 4, -56, 2, -46, -6, -43, -14, -46}, true);
        shape(MILK, {-14, -51, -7, -52, -7, -45, -13, -47});
        for (int x : {-5, -2, 1})
            rect(x, -51, 1, 4, DARK);
        oval(P(7, -56), P(3, 3), INK);
        oval(P(7, -56), P(2, 2), GOLD);
        shape(RED, {-11, -45, -3, -43, 8, -48, 10, -44, -3, -39, -10, -41}, true);
    }
    void blade(P lean, double swing) {
        auto wind = smooth(0.0, 0.29, swing);
        auto sweep = smooth(0.29, 0.61, swing);
        auto recover = smooth(0.65, 1.0, swing);
        // Foreshorten the blade as it sweeps across the foreground.
        auto angle = std::lerp(-0.42, -2.95, wind) + 2.92 * sweep;
        angle = std::lerp(angle, -0.42, recover);
        auto hand =
            P(-9 + 23 * wind - 32 * sweep + 9 * recover, -31 - 6 * wind + 9 * sweep - 3 * recover).round();
        line(P(4, -39), hand, INK, 10);
        line(P(4, -39), hand, STEEL, 6);
        oval(P(5, -40), P(9, 8), INK);
        oval(P(5, -40), P(8, 7), STEEL);
        oval(P(4, -42), P(7, 4), ICE);
        rect(0, -45, 7, 2, MILK);
        rect(-1, -37, 12, 2, GOLD);
        transform(lean + hand, angle, P(0.45 + 0.55 * std::abs(cos(angle)), 1));
        shape(ICE, {-47, 0, -38, -3, -6, -3, -6, 3, -38, 3}, true);
        shape(MILK, {-46, 0, -37, -2, -7, -2, -7, 0});
        shape(GOLD, {-8, -8, -5, -6, -4, 6, -8, 8, -7, 2, -7, -2}, true);
        rect(-5, -2, 14, 4, INK);
        oval(P(9, 0), P(3, 3), GOLD);
        oval(P{}, P(5, 5), INK);
        oval(P{}, P(4, 3), STEEL);
        rect(-3, -3, 5, 2, ICE);
    }
    void trail(double swing) {
        if (swing < 0.30 || swing >= 0.81)
            return;
        transform(BASE + P(-11, -33));
        double phase = (swing - 0.30) / 0.51;
        for (int layer = 0; layer < 2; layer++) {
            P v[50];
            for (int i = 0; i <= 24; i++) {
                double u = i / 24., a = std::lerp(-0.4 + 3.4 * phase, std::min(4.1, 0.9 + 5.6 * phase), u);
                v[i] = {74 * cos(a), 22 * sin(a)};
                v[49 - i] = v[i] - P(cos(a), sin(a)) * ((15 - 9 * layer) * sin(pi * u) * (1 - phase));
            }
            polygon(layer ? MILK : rgb(0xffb550), v, 50);
        }
    }
    void draw(int tick, bool running, double swing, double rear) {
        std::fill_n(pixels, 160 * 96, 0u);
        double phase = 2 * pi * (tick % 96) / 96, gait = 2 * pi * (tick % 20) / 20;
        int bob = int(round(running ? 2 * sin(gait * 2) : sin(phase)));
        int flow = int(round(3 * sin(phase - 0.8))) + int(running) * 3;
        double lunge = round(11 * sin(pi * swing) * smooth(0.2, 0.5, swing));
        leg(-11, gait + pi, false, running, rear);
        leg(20, gait + 0.6, false, running, rear);
        leg(-19, gait, true, running, rear);
        leg(13, gait + pi + 0.6, true, running, rear);
        horse(bob, flow, int(round(sin(phase - 0.5))));
        P lean = BASE + P(-lunge, bob + round(sin(phase)) + round(lunge * 0.35));
        transform(lean);
        rider(flow);
        blade(lean, swing);
        trail(swing);
    }
};
} // namespace knight
