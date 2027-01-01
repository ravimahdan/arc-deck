// Arc Deck: a start menu that shows every app at once and lights up matches as you type.
// It is built shortly after login and after changes, and then kept ready. All mouse handling goes through one
// place (Deck._under), so an app tile is just a box, an icon and a label.
const AccountsService = imports.gi.AccountsService;
const Applet = imports.ui.applet;
const AppletManager = imports.ui.appletManager;
const AppFavorites = imports.ui.appFavorites;
const Clutter = imports.gi.Clutter;
const FileUtils = imports.misc.fileUtils;
const Gdk = imports.gi.Gdk;
const GdkPixbuf = imports.gi.GdkPixbuf;
const Gettext = imports.gettext;
const Gio = imports.gi.Gio;
const GLib = imports.gi.GLib;
const Gtk = imports.gi.Gtk;
const GnomeSession = imports.misc.gnomeSession;
const Main = imports.ui.main;
const Pango = imports.gi.Pango;
const PopupMenu = imports.ui.popupMenu;
const Settings = imports.ui.settings;
const SignalManager = imports.misc.signalManager;
const St = imports.gi.St;
const Util = imports.misc.util;
const Cinnamon = imports.gi.Cinnamon;
const CinnamonDesktop = imports.gi.CinnamonDesktop;
const CMenu = imports.gi.CMenu;

const UUID = "arc-deck@ravimahdan";
const appsys = Cinnamon.AppSystem.get_default();

Gettext.bindtextdomain(UUID, GLib.get_home_dir() + '/.local/share/locale');
// Texts that Cinnamon has too, such as "Log Out", use its translation until there is one here.
function _(text) {
    const own = Gettext.dgettext(UUID, text);
    return own == text ? Gettext.gettext(text) : own;
}
function ngettext(one, many, n) { return Gettext.dngettext(UUID, one, many, n); }

const THEMES = {
    dark: {on: '#eef4f8', solid: '#0d141b', seg: '#0f171f', card: '#18222c', raised: '#243240', hover: '#2c3c4b', ring: '#354757', line: '#46596a', mut: '#9cadbb', soft: '#b9c7d2', tx: '#d0dbe4', hi: '#e4ecf2', red: '#e8736c'},
    light: {on: '#f4f9fb', solid: '#cdd8e0', seg: '#e2e9ee', card: '#f6f9fb', raised: '#e6edf1', hover: '#dbe4ea', ring: '#c2cfd8', line: '#a9b8c4', mut: '#566878', soft: '#3c4d5b', tx: '#24323e', hi: '#1a2731', red: '#b34139'},
    paper: {on: '#f4f9fb', solid: '#ddd3c2', seg: '#e6ddcd', card: '#f8f3e9', raised: '#ece4d5', hover: '#dfd4c0', ring: '#cbbda5', line: '#b3a48a', mut: '#665a48', soft: '#4d4335', tx: '#352d22', hi: '#1f1912', red: '#a93a2c'}
};
// line and fill colour on dark themes, then on light themes
const ACCENTS = {
    arc: ['#5cc4d8', '#176579', '#0f6b80', '#1a7587'], ember: ['#e0ab66', '#7a4f1c', '#885716', '#92601f'],
    fern: ['#69c287', '#28683d', '#256f3e', '#2e7947'], cobalt: ['#84acf1', '#345b9d', '#2b5fb7', '#3769c1'],
    iris: ['#bb9cf1', '#6a4ba0', '#734aba', '#7b58b8'], rose: ['#ea90b4', '#933f61', '#aa3664', '#b4416f']
};
// how much accent goes into the surfaces, on dark and on light themes
const TINTS = {off: [0, 0], soft: [.16, .07], strong: [.34, .16]};
// spacing: top bar, bottom bar, inside and between category rows, between panels, window edge, extra per app line, extra per list row
const SPACING = {compact: [72, 46, 2, 6, 8, 10, 0, 2], cozy: [84, 48, 4, 8, 10, 12, 0, 8], comfy: [100, 58, 10, 14, 14, 18, 12, 14]};
// the same for the calm look
const CALM = {compact: [48, 44, 2, 14, 14, 22, 0, 9], cozy: [52, 46, 3, 18, 16, 24, 5, 11], comfy: [60, 52, 4, 24, 20, 28, 12, 15]};
// icon size in the grid: size of a pinned icon, and of one in the list
const PINS = [[28, 19], [34, 22], [46, 26], [60, 34], [72, 41]], LISTED = [[28, 18], [34, 22], [46, 29], [60, 37], [72, 45]];
// what the sliders offer: from, to, step, and the value a new menu has
const RANGE = {iconSize: [28, 72, 2, 46], spacing: [0, 100, 5, 50], textSize: [85, 145, 5, 100]};
// until version 1.5 these two had three choices each. Old name: new name, and what the choices are now
const WERE = {'icon-size': ['icon-pixels', {small: 34, medium: 46, large: 60}], 'spacing': ['space', {compact: 0, cozy: 50, comfy: 100}]};
// spacing: extra height of a line in a list
const LINES = [[0, 0], [50, 4], [100, 16]];
const LEAST = [880, 560];       // smallest window
const SIZES = [85, 100, 115, 130, 145];
const FIRST = ['internet', 'accessories', 'development', 'office', 'graphics', 'multimedia'];
const JOIN = {'webapps-webapps': 'Internet', 'Other': 'Accessories'};       // small categories shown inside a bigger one
const SYSTEM = ['Preferences', 'Administration'];

// Cinnamon before 6.6 doesn't come with the xsi symbols; every icon theme has these instead.
const PLAIN = {'xsi-shutdown': 'system-shutdown', 'xsi-log-out': 'system-log-out', 'xsi-lock-screen': 'system-lock-screen', 'xsi-preferences': 'preferences-system', 'xsi-cpu': 'applications-system'};
const sym = n => Gtk.IconTheme.get_default().has_icon(n + '-symbolic') ? n : PLAIN[n] || n.slice(4);

const rgb = h => [1, 3, 5].map(i => parseInt(h.substr(i, 2), 16) / 255);
const mix = (a, b, t) => '#' + [1, 3, 5].map(i => Math.round(parseInt(a.substr(i, 2), 16) * (1 - t) + parseInt(b.substr(i, 2), 16) * t).toString(16).padStart(2, '0')).join('');
const fade = (h, a) => `rgba(${[1, 3, 5].map(i => parseInt(h.substr(i, 2), 16)).join(',')},${a})`;
const plain = s => (s || '').normalize('NFKD').replace(/\p{M}/gu, '').toLowerCase();
// The name in three parts, the middle one being what was searched for.
function found(name, s) {
    const j = plain(name).indexOf(s), out = ['', '', ''];
    if (j < 0) return null;
    let at = 0, part = 0;
    for (const ch of name) {
        const n = plain(ch).length;      // 0 for an accent of its own, which stays with its letter
        if (n) part = at >= j + s.length ? 2 : at + n > j ? 1 : 0;
        out[part] += ch;
        at += n;
    }
    return out;
}
// The label's real width: its font is only settled once its style has been worked out.
const wide = l => { l.ensure_style(); return l.get_preferred_width(-1)[1]; };
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
// the value at x on a line through these points
const along = (points, x) => { const i = clamp(points.findIndex(p => p[0] >= x), 1, points.length - 1), [a, b] = [points[i - 1], points[i]]; return Math.round(a[1] + (b[1] - a[1]) * (clamp(x, points[0][0], points[points.length - 1][0]) - a[0]) / (b[0] - a[0])); };
// spacing from 0 (compact) over 50 (cozy) to 100 (comfy), and on in the same direction
const spaced = (t, v) => { const [a, b, k] = v < 50 ? [t.compact, t.cozy, v / 50] : [t.cozy, t.comfy, v / 50 - 1]; return a.map((n, i) => Math.round(n + (b[i] - n) * k)); };
// a value the slider can have, whatever the settings file says
const sane = (v, prop) => Number.isFinite(v) ? clamp(v, RANGE[prop][0], RANGE[prop][1]) : RANGE[prop][3];
const byName = (a, b) => a.name.localeCompare(b.name, undefined, {sensitivity: 'base', ignorePunctuation: true});

function draw(w, h, paint) {
    const a = new St.DrawingArea({width: w, height: h});
    a.connect('repaint', () => { const cr = a.get_context(); try { paint(cr, w, h); } finally { cr.$dispose(); } });
    return a;
}

function loadApps() {
    const groups = new Map(), seen = new Set();
    const walk = (dir, top) => {
        const it = dir.iter();
        let t;
        while ((t = it.next()) != CMenu.TreeItemType.INVALID) {
            if (t == CMenu.TreeItemType.DIRECTORY) {
                const d = it.get_directory();
                if (d.get_is_nodisplay()) continue;
                let g = top;
                if (!g) {
                    const id = JOIN[d.get_menu_id()] || d.get_menu_id();
                    g = groups.get(id);
                    if (!g) groups.set(id, g = {id, name: '', apps: []});
                    if (id == d.get_menu_id()) g.name = id == 'Multimedia' && d.get_name() == 'Sound & Video' ? 'Media' : d.get_name();
                    else if (!g.name) g.name = d.get_name();
                }
                walk(d, g);
            } else if (t == CMenu.TreeItemType.ENTRY && top) {
                const app = appsys.lookup_app(it.get_entry().get_desktop_file_id());
                if (!app || app.get_nodisplay() || seen.has(app.get_id())) continue;
                seen.add(app.get_id());
                top.apps.push({app, id: app.get_id(), name: app.get_name(), desc: (app.get_description() || '').split('\n')[0]});
            }
        }
    };
    walk(appsys.get_tree().get_root_directory(), null);
    const rank = g => { const i = FIRST.indexOf(g.id.toLowerCase()); return i < 0 ? 99 : i; };
    const all = [...groups.values()].filter(g => g.apps.length);
    all.forEach(g => { g.apps.sort(byName); g.sys = SYSTEM.includes(g.id); });
    return [all.filter(g => !g.sys).sort((a, b) => rank(a) - rank(b) || a.name.localeCompare(b.name)), all.filter(g => g.sys).sort((a, b) => SYSTEM.indexOf(a.id) - SYSTEM.indexOf(b.id))];
}

// Letters to change, add, drop or swap to turn what was typed into the start of a word.
function typos(s, w) {
    let best = 9;
    for (let n = s.length - 1; n <= Math.min(w.length, s.length + 1); n++) {
        const d = [];
        for (let i = 0; i <= s.length; i++) for (let j = (d[i] = [i], 0); j <= n; j++) {
            if (!i) d[0][j] = j;
            else if (j) {
                d[i][j] = Math.min(d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + (s[i - 1] == w[j - 1] ? 0 : 1));
                if (i > 1 && j > 1 && s[i - 1] == w[j - 2] && s[i - 2] == w[j - 1]) d[i][j] = Math.min(d[i][j], d[i - 2][j - 2] + 1);
            }
        }
        best = Math.min(best, d[s.length][n]);
    }
    return best;
}
// Used only when nothing matches as typed: small spelling slips.
function near(a, s) {
    if (s.length < 3) return 0;
    const most = s.length > 5 ? 2 : 1, d = Math.min(...a.w.map(w => typos(s, w) + (w[0] != s[0] ? s.length < 5 ? 9 : .5 : 0)), 9);
    return d <= most ? 50 - 10 * d - a.n.length / 50 : 0;
}
function score(a, s, pinned) {
    if (!a.n) {
        a.n = plain(a.name);
        a.w = a.n.split(/[\s\-_(]+/).filter(Boolean);
        a.first = a.w.map(x => x[0]).join('');
        a.k = plain(a.app.get_keywords()).split(/[;,]+/).map(x => x.trim()).filter(Boolean);
        a.d = plain(a.desc).split(/[^\p{L}\p{N}]+/u);
        a.i = plain(a.id.replace(/\.desktop$/, ''));
    }
    let r = 0;
    if (a.n.startsWith(s)) r = 100;
    else if (a.w.some(x => x.startsWith(s))) r = 80;
    else if (s.length > 1 && a.first.startsWith(s)) r = 70;
    else if (a.n.includes(s)) r = 50;
    else if (s.length > 2 && a.k.some(x => x.startsWith(s))) r = 30;
    else if (s.length > 2 && a.d.some(x => x.startsWith(s))) r = 15;
    else if (s.length > 2 && a.i.includes(s)) r = 10;
    return r ? r + (pinned ? 8 : 0) - a.n.length / 50 : 0;
}

class Deck {
    constructor(applet, monitor, keep) {
        this.a = applet;
        this.mon = monitor;
        this.tiles = [];
        this.sel = null;
        this.query = keep ? keep.query : '';
        this.page = keep ? keep.page : 0;
        this.byMouse = keep ? keep.byMouse : null;      // which was used last, mouse or keys; null: just opened
        // Calm lights one thing at a time. An app can be in the list on the left and on the right: `spot` says where it is lit.
        this.spot = 'row';
        this.quiet = false;     // the mouse is on a button, so no app is lit
        this.turn = 0;
        this.spin = this.wheel = 0;
        this.timers = {};
        this.full = applet.view == 'full';
        this.area = this.full ? applet.area(monitor) : monitor;      // where the menu may be
        this.fits = applet.fits(monitor);
        this.ic = applet.now('iconSize');      // in the app list
        this.pin = along(PINS, this.ic);
        this.calm = applet.look != 'full';      // flat, no dial, quiet colours
        const room = applet.now('spacing'), roomy = this.full && monitor.height / global.ui_scale >= 1200;      // a big full screen has room for more
        [this.topH, this.botH, this.air, this.sep, this.gap, this.pad, this.more, this.rowMore] = spaced(this.calm ? CALM : SPACING, !roomy ? room : room < 50 ? room * 2 : 70 + room * .6);
        this.lineMore = along(LINES, room);      // in a list
        this.names = this.full ? applet.namesFull : applet.namesWindow;
        this.c = Object.assign({}, THEMES[applet.theme] || THEMES.dark);
        this.lightIcons = applet.theme != 'dark';
        const ac = ACCENTS[applet.accent] || ACCENTS.arc;
        this.c.b = ac[this.lightIcons ? 2 : 0];
        this.c.f = ac[this.lightIcons ? 3 : 1];
        const tint = (TINTS[applet.tint] || TINTS.off)[this.lightIcons ? 1 : 0];
        if (tint) for (const k of ['solid', 'seg', 'card', 'raised', 'hover', 'ring', 'line']) this.c[k] = mix(this.c[k], this.lightIcons ? this.c.b : this.c.f, tint);
        if (tint) this.c.mut = mix(this.c.mut, this.c.soft, applet.tint == 'strong' ? .6 : .25);      // keeps small text readable
        if (applet.live == 'glow' && this.lightIcons) this.c.mut = mix(this.c.mut, this.c.soft, .5);
        if (applet.look != 'full' && this.lightIcons) this.c.hover = mix(this.c.ring, this.c.line, .25);      // no cards behind it, so it needs more depth
        this.c.menu = fade(this.c.solid, .97);
        this.c.pick = this.lightIcons ? this.c.card : this.c.hover;      // the chosen option in a row of options
        this.R = applet.corners == 'square' ? 3 : 18;
        this.q = applet.corners == 'square' ? 2 : 10;
        this.groups = applet.groups || (applet.groups = loadApps());
        // without categories: everything in one, without a heading
        this.flat = applet.order == 'az';
        if (this.flat) this.groups = this.groups.az || (this.groups.az = this.groups.map(p => p.length ? [{id: 'az', name: '', apps: [].concat(...p.map(g => g.apps)).sort(byName)}] : []));
        this.apps = [].concat(...this.groups.map(p => [].concat(...p.map(g => g.apps))));
        this.measure();
        this.build();
        if (keep && keep.panel) this.openPanel();
    }

    // ---- sizes. Everything is in design units: P() gives stage pixels, F() gives a CSS size.
    P(n) { return Math.round(n * this.Z * global.ui_scale); }
    U(px) { return px / this.Z / global.ui_scale; }
    F(n) { return (n * this.Z).toFixed(2) + 'px'; }
    T(em) { return `font-size: ${this.F(16 * this.fs * em)};`; }

    measure() {
        const ui = global.ui_scale, m = this.area;
        const num = (x, or) => Number.isFinite(x) && x > 0 ? x : or;
        const held = this.a.sliding;      // while a slider moves, the window keeps its size
        let fs = this.a.now('textSize') / 100, W, H;
        this.panelH = 0;
        this.top = this.flat || this.a.heads == 'top' || this.calm && this.a.heads == 'auto';
        if (this.full) {
            this.Z = Math.min(1, m.width / ui / 1600, m.height / ui / 900);
            W = m.width / ui / this.Z; H = m.height / ui / this.Z;
            fs *= clamp(H / 1080, 1, 1.25);
            this.lw = Math.round((this.calm ? 250 : 330) * Math.max(1, fs * .87));
        } else {
            for (const p of Main.panelManager.getPanelsInMonitor(this.mon.index))
                if (p && (p.panelPosition == 0 || p.panelPosition == 1)) this.panelH += p.height / ui;
            const mw = m.width / ui - 40, mh = m.height / ui - this.panelH - 24;
            this.Z = Math.min(1, mw / 1400, mh / 860);
            this.lw = Math.round((this.calm ? 230 : 300) * Math.max(1, fs * .9));
            this.fs = fs;
            const top = mh / this.Z, wide = Math.min(1880, mw / this.Z), base = 890 + Math.max(0, fs - 1) * 260;
            // one app per line always scrolls: a narrow, tall window
            if (this.single) { W = Math.min(LEAST[0] * Math.max(1, fs), wide); H = W * 1.15; }
            // otherwise the smallest window that shows every app without scrolling and keeps a wide shape
            else for (W = Math.min(1450, wide); ; W = Math.min(W + 50, wide)) {
                H = this.need(W);
                if (H <= Math.min(top, W * .62) || W >= wide) break;
            }
            if (!this.single) for (const w of [W + 50, W + 100].map(x => Math.min(x, wide))) if (this.need(w) < H - 40) { W = w; H = this.need(w); break; }
            H = Math.min(top, Math.max(H, base));
            const winW = held ? held.W : num(this.a.winW, 0), winH = held ? held.H : num(this.a.winH, 0);
            if (winW || winH) {
                if (winW) W = clamp(winW, LEAST[0], mw / this.Z);
                this.lw = this.calm ? Math.round(clamp(W * .19, 200, this.lw)) : Math.round(clamp(W * .24, 250, this.lw));
                if (this.a.heads == 'auto' && !this.calm && !this.flat) this.top = W < 1300;
                H = clamp(winH || Math.max(this.single ? W * 1.15 : this.need(W), 700), LEAST[1], top);
            }
        }
        this.fs = fs; this.W = W; this.H = H;
        if (this.a.heads != 'auto' || this.calm || this.flat) return;
        // above in a narrow window, where the column would cost too much width; otherwise whichever scrolls less
        this.top = false; const side = this.need(W);
        this.top = true; const above = this.need(W);
        this.top = W < 1300 ? !(side <= H && above > H) : side > H && above < side;
    }
    get asList() { return this.a.shape == 'list' || this.a.shape == 'columns'; }
    get single() { return this.a.shape == 'list'; }      // one app per line
    get pinIc() { return this.pin * this.fs; }
    get pinH() { return this.rowMore + (31 + Math.max(0, this.pin - 26)) * this.fs; }      // height of a pinned app
    get listIc() { return along(LISTED, this.ic); }
    get headW() { return this.top ? 0 : 7.3 * 16 * this.fs; }      // category names stand beside the apps,
    get headH() { return this.top ? 27 * this.fs : 0; }            // or above them
    get pageH() { return this.flat ? 0 : this.headH; }      // the results have a heading in any case
    gridW(W) { return W - 2 * this.pad - this.lw - this.gap - 38 - this.headW; }
    cols(W, page, names) {
        const few = this.asList ? 2 : 3;
        let n = this.single ? 1 : this.asList ? clamp(Math.floor(this.gridW(W) / (190 * this.fs)), 1, 8) : clamp(Math.floor(this.gridW(W) / (names ? Math.max(76 * this.fs, this.ic * 1.5) : this.ic * 1.45)), 3, 18);
        const lines = k => this.groups[page].reduce((t, g) => t + Math.ceil(g.apps.length / k), 0);
        while (n > few && lines(n - 1) == lines(n)) n--;
        return [n, lines(n)];
    }
    get chrome() { return 2 * this.pad + this.topH + this.botH + 2 * this.gap; }
    least(names) { return this.asList ? Math.max(30 * this.fs, this.listIc + 8) + this.lineMore : (names ? 39 * this.fs + this.ic + 9 : this.ic * 1.42) + this.more; }      // height of one line of apps
    need(W) {
        const [, l] = this.cols(W, 0, this.names), g = this.groups[0].length;
        return l * this.least(this.names) + g * (2 * this.air + 1 + this.pageH) + (g - 1) * this.sep + this.chrome + 2;
    }

    // ---- building blocks
    box(parent, x, y, w, h, style, extra) {
        const a = new St.Widget(Object.assign({x: this.P(x), y: this.P(y), width: this.P(w), height: this.P(h), style: style || null}, extra));
        parent.add_actor(a);
        return a;
    }
    text(parent, x, y, w, h, s, style, align, lines) {
        const l = new St.Label({x: this.P(x), y: this.P(y), width: this.P(w), text: s || '', style: style || null});
        if (h) l.height = this.P(h);
        const t = l.clutter_text;
        t.ellipsize = Pango.EllipsizeMode.END;
        if (lines) { t.line_wrap = true; t.line_wrap_mode = Pango.WrapMode.WORD_CHAR; } else t.single_line_mode = true;
        if (align) { t.x_align = Clutter.ActorAlign.FILL; t.line_alignment = align == 'c' ? Pango.Alignment.CENTER : Pango.Alignment.RIGHT; l.style = (l.style || '') + `text-align: ${align == 'c' ? 'center' : 'right'};`; }
        parent.add_actor(l);
        return l;
    }
    symbol(parent, name, size, w, h, color) {
        const i = new St.Icon({icon_name: sym(name), icon_type: St.IconType.SYMBOLIC, icon_size: Math.round(size * this.Z), style: `color: ${color};`});
        const p = this.P(size);
        i.set_position(this.P(w / 2) - p / 2, this.P(h / 2) - p / 2);
        parent.add_actor(i);
        return i;
    }
    // A ring that sweeps round the button, like the one round the photo, while the symbol makes a small move of its own.
    sweep(b, size, icon, color, move, x, y) {
        const z = this.P(size), lw = 2 * this.Z * global.ui_scale, E = Clutter.AnimationMode, u = this.Z * global.ui_scale;
        const ring = draw(z, z, cr => { cr.setSourceRGB(...rgb(color)); cr.setLineWidth(lw); cr.setLineCap(1); cr.arc(z / 2, z / 2, z / 2 - lw * .75, -Math.PI * .5, Math.PI * 1.25); cr.stroke(); });
        ring.set_pivot_point(.5, .5); ring.opacity = 0; ring.set_position(this.P(x || 0), this.P(y || 0)); b.add_actor(ring);
        const grow = size > 40 ? 1.08 : 1.18;
        icon.set_pivot_point(.5, .5);
        const go = {turn: on => ({rotation_angle_z: on ? 90 : 0}), spin: on => ({rotation_angle_z: on ? 360 : 0}), }[move], nudge = {hop: ['translation_y', -3 * u], slide: ['translation_x', 2 * u]}[move];
        b._enter = on => {
            if (on) { ring.rotation_angle_z = -220; ring.ease({rotation_angle_z: 0, duration: 700, mode: E.EASE_OUT_CUBIC}); }
            ring.ease({opacity: on ? 255 : 0, duration: on ? 120 : 260, mode: E.EASE_OUT_QUAD});
            icon.ease(Object.assign({scale_x: on ? grow : 1, scale_y: on ? grow : 1, duration: on ? 320 : 220, mode: on ? E.EASE_OUT_BACK : E.EASE_OUT_QUAD}, go ? go(on) : {}));
            if (!nudge) return;
            const [prop, by] = nudge, home = () => icon.ease({[prop]: 0, duration: 260, mode: E.EASE_OUT_BACK});
            if (on) icon.ease({[prop]: by, duration: 150, mode: E.EASE_OUT_QUAD, onComplete: home}); else home();
        };
    }
    // A clickable area. `base`/`over` are style strings; run is called on release.
    hot(a, run, base, over) { a.reactive = true; a._run = run; if (over) { a._base = base; a._over = over; } if (base) a.style = base; return a; }

    // Does the app name an icon that isn't there? Then it gets the general one instead of an empty space.
    lost(app) {
        const info = app.app.get_app_info(), g = info && info.get_icon();
        if (!g) return false;
        if (g instanceof Gio.FileIcon) return this.a.missing(g.get_file().get_path());
        return !Gtk.IconTheme.get_default().lookup_by_gicon(g, 48, 0);
    }
    // Every app sits on the same tile. Its picture comes with the menu; an app without one gets its normal icon on the tile.
    icon(app, size) {
        size = Math.round(size);
        const own = n => !this.lost(app) && app.app.create_icon_texture(n) || new St.Icon({icon_name: 'application-x-executable', icon_size: n});
        if (this.a.iconStyle == 'desktop') return own(size);
        const light = this.lightIcons, sq = this.a.corners == 'square', gap = Math.round(size / 16), n = size - 2 * gap;
        const tile = `margin: ${gap}px; border: 1px solid ${fade(this.c.b, light ? .4 : .5)}; border-radius: ${Math.round(size * (sq ? .08 : .21))}px; background-gradient-direction: vertical; ` +
            (light ? 'background-gradient-start: #fbfdfe; background-gradient-end: #dde6ec;' : 'background-gradient-start: #2a3b4d; background-gradient-end: #1b2634;');
        const face = [app.id + '.svg', app.id + '.png'].find(f => this.a.faces.has(f));
        if (face) {
            const file = Gio.File.new_for_path(`${this.a.path}/icons/${light ? 'light' : 'dark'}/${face}`);
            return new St.Icon({gicon: new Gio.FileIcon({file}), icon_size: n - 2, style: tile});
        }
        const pad = Math.round(n * .13), i = own(n - 2 * pad - 2);
        if (i instanceof St.Icon) i.style = `${tile} padding: ${pad}px;`;
        return i;
    }

    // ---- the menu itself
    build() {
        const c = this.c, {W, H, pad, gap, lw} = this, R = this.R;
        const m = this.area, ui = global.ui_scale;
        const w = this.full ? m.width : this.P(W), h = this.full ? m.height : this.P(H);
        let x = m.x, y = m.y;
        if (!this.full) {
            x += Math.round((m.width - w) / 2);
            const g = 8 * ui, side = this.a.orientation, ph = this.a.panel ? this.a.panel.height : this.panelH * ui;
            y += side == St.Side.TOP ? ph + g : side == St.Side.BOTTOM ? m.height - ph - g - h : Math.round((m.height - h) / 2);
        }
        this.root = new St.Widget({x, y, width: w, height: h, reactive: true, clip_to_allocation: true, accessible_name: _('Arc Deck menu'),
            style: this.full ? `background-color: ${c.solid}; color: ${c.tx}; ${this.T(1)}` : `background-color: ${c.menu}; border: 1px solid ${c.hover}; border-radius: ${this.F(R + 8)}; color: ${c.tx}; ${this.T(1)}`});
        this.a.shade.add_actor(this.root);
        this.live = null;
        this.cardBg = this.a.live == 'off' ? c.card : fade(c.card, this.a.live == 'glow' && !this.lightIcons ? .68 : .82);
        const card = this.calm ? 'background-color: transparent; ' : `background-color: ${this.cardBg}; border-radius: ${this.F(R)};`, meH = this.topH;
        const rx = pad + lw + gap, rw = W - pad - rx;
        if (this.calm) this.calmMe(this.box(this.root, pad, pad, lw, meH), lw, meH); else this.buildMe(this.box(this.root, pad, pad, lw, meH, card), lw, meH);
        this.buildTop(this.box(this.root, rx, pad, rw, this.topH, this.calm ? `background-color: ${this.cardBg}; border-radius: ${this.F(this.q + 2)};` : card + `border: 1px solid ${c.hover};`), rw);
        const ly = pad + meH + gap, by = H - pad - this.botH;
        this.left = this.box(this.root, pad, ly, lw, by - gap - ly, card);
        if (this.calm) this.calmLeft(this.left, lw, by - gap - ly); else this.buildLeft(this.left, lw, by - gap - ly);
        this.pages = [0, 1].map(i => this.buildPage(i, rx, ly, rw, by - gap - ly, card));
        this.root.set_child_above_sibling(this.topBox, null);
        this.buildBottom(this.box(this.root, pad, by, W - 2 * pad, this.botH, card), W - 2 * pad);
        this.tip = new St.Label({visible: false, style: `background-color: ${c.solid}; border: 1px solid ${c.b}; color: ${c.hi}; border-radius: ${this.F(this.q)}; padding: ${this.F(3)} ${this.F(10)}; ${this.T(1)}`});
        this.root.add_actor(this.tip);
        this.buildGrips();
    }

    // ---- the calm look: a small photo and name, and a plain list of pinned apps
    face(s) {
        const all = this.a.photo;
        if (!all) return null;
        const k = s / Math.min(all.get_width(), all.get_height()), size = n => Math.max(s, Math.round(n * k));
        const pix = all.scale_simple(size(all.get_width()), size(all.get_height()), GdkPixbuf.InterpType.BILINEAR);
        return draw(s, s, cr => { cr.arc(s / 2, s / 2, s / 2, 0, 2 * Math.PI); cr.clip(); Gdk.cairo_set_source_pixbuf(cr, pix, (s - pix.get_width()) / 2, (s - pix.get_height()) / 2); cr.paint(); });
    }
    calmMe(p, w, h) {
        const c = this.c, n = 40, b = this.hot(this.box(p, 0, 0, w, h, null, {accessible_name: _('Account details')}), () => this.a.run(['cinnamon-settings', 'user']));
        this.photo = this.face(this.P(n));
        if (this.photo) { this.photo.set_position(this.P(8), this.P((h - n) / 2)); b.add_actor(this.photo); } else { this.photo = this.symbol(b, 'avatar-default', 28, n, h, c.mut); this.photo.x += this.P(8); }
        this.photo.set_pivot_point(.5, .5);
        this.sweep(b, n + 12, this.photo, c.b, '', 2, (h - n - 12) / 2);
        const sweep = b._enter, name = this.text(b, n + 20, h / 2 - 11 * this.fs, w - n - 20, 0, GLib.get_real_name() || GLib.get_user_name(), `color: ${c.tx};`);
        b._enter = on => {
            sweep(on);
            name.style = `color: ${on ? c.hi : c.tx};`;
            name.ease({translation_x: on ? this.P(4) : 0, duration: 220, mode: Clutter.AnimationMode.EASE_OUT_QUAD});
        };
    }
    calmLeft(p, w, h) {
        const c = this.c, fs = this.fs, rh = this.pinH, y = 30 * fs, ic = this.pinIc;
        this.lt = this.text(p, 8, this.air + 3, w - 16, 0, _('Pinned'), `color: ${c.mut}; ${this.T(.87)}`);
        this.rows = [];
        for (let i = 0; i < clamp(Math.floor((h - y) / rh), 1, 9); i++) {
            const r = this.box(p, 0, y + i * rh, w, rh);
            r.reactive = true;
            r._run = () => this.launch(r._app);
            r._ic = this.box(r, 8, (rh - ic) / 2, ic, ic);
            r._t = this.text(r, 18 + ic, rh / 2 - 10.5 * fs, w - 26 - ic, 0, '', '');
            this.rows.push(r);
        }
    }
    buildMe(p, w, h) {
        const c = this.c, u = h - 20, z = this.P(u), lw = 3.6 * this.Z * global.ui_scale;
        const ph = this.hot(this.box(p, 20, 10, u, u, null, {accessible_name: _('Account details')}), () => this.a.run(['cinnamon-settings', 'user']));
        const ring = (col, from, to) => draw(z, z, cr => { cr.setSourceRGB(...rgb(col)); cr.setLineWidth(lw); cr.setLineCap(1); cr.arc(z / 2, z / 2, z / 2 - lw, from, to); cr.stroke(); });
        ph.add_actor(ring(c.ring, 0, 2 * Math.PI));
        this.arc = ring(c.b, -Math.PI * .5, Math.PI * 1.2);
        this.arc.set_pivot_point(.5, .5);
        ph.add_actor(this.arc);
        const s = this.P(u - 14);
        this.photo = this.face(s);
        if (this.photo) {
            this.photo.set_position(Math.round((z - s) / 2), Math.round((z - s) / 2));
            ph.add_actor(this.photo);
        } else this.photo = this.symbol(ph, 'avatar-default', u / 2, u, u, c.mut);
        this.photo.set_pivot_point(.5, .5);
        ph._enter = on => {
            this.photo.ease({scale_x: on ? 1.08 : 1, scale_y: on ? 1.08 : 1, duration: 250, mode: Clutter.AnimationMode.EASE_OUT_QUAD});
            if (on) this.arc.ease({rotation_angle_z: this.spin += 360, duration: 900, mode: Clutter.AnimationMode.EASE_IN_OUT_QUAD});
        };
        const tx = 20 + u + 15, tw = w - tx - 10, fs = this.fs;
        const name = GLib.get_real_name() || GLib.get_user_name(), y = h / 2 - 23 * fs;
        this.text(p, tx, y, tw, 0, name, `color: ${c.hi}; font-weight: 500; ${this.T(1.25)}`);
        this.date = this.text(p, tx, y + 28 * fs, tw, 0, '', `color: ${c.mut}; ${this.T(.9)}`);
    }

    buildTop(p, w) {
        const c = this.c, fs = this.fs, h = this.topH;
        let x = w - 14;
        const round = (icon, tip, run) => {
            x -= 38;
            const st = `border-radius: ${this.F(this.a.corners == 'square' ? 2 : 19)}; background-color: `;
            const b = this.hot(this.box(p, x, (h - 38) / 2, 38, 38, null, {accessible_name: tip}), run, st + (this.calm ? 'transparent' : c.raised) + ';', st + c.hover + ';');
            this.sweep(b, 38, this.symbol(b, icon, 18, 38, 38, this.calm ? c.mut : c.soft), c.b, icon == 'xsi-preferences' ? 'turn' : '');
            b._tip = tip;
            x -= this.calm ? 0 : 12;
            return b;
        };
        round(this.full ? 'xsi-view-restore' : 'xsi-view-fullscreen', this.full ? _('Back to window') : _('Full screen'), () => this.a.change('view', this.full ? 'window' : 'full'));
        this.gear = round('xsi-preferences', _('Menu settings'), () => this.panel ? this.closePanel() : this.openPanel(true));
        // In a narrow window with large text the clock, then the number of results, give way to what is typed.
        const spare = x - (14 + 176 * fs) - 20 - 170 * fs, showClock = !this.calm && spare > 56 * fs, showCount = spare - (showClock ? 56 * fs : 0) > 14 + 150 * fs * .6;
        if (!this.calm) {
            if (showClock) x -= 56 * fs;
            this.clock = this.text(p, x, h / 2 - 14 * fs, 60 * fs, 0, '', `color: ${c.hi}; ${this.T(1.3)}`);
        }
        x -= 14;
        const sw = 176 * fs, sh = 40 * Math.max(1, fs * .95);
        x -= sw;
        const seg = this.box(p, x, (h - sh) / 2, sw, sh, this.calm ? null : `background-color: ${c.seg}; border-radius: ${this.F(this.q)};`);
        this.tabs = [_('Apps'), _('System')].map((t, i) => {
            const tw = (sw - 6) / 2, b = this.hot(this.box(seg, 3 + i * tw, 3, tw, sh - 6), () => this.go(i));
            const E = Clutter.AnimationMode, back = this.box(b, 0, 0, tw, sh - 6, `background-color: ${this.calm ? c.hover : fade(c.hover, .6)}; border-radius: ${this.F(this.q)};`, {opacity: 0, scale_x: .7, scale_y: .7});
            const l = b._label = this.text(b, 2, (sh - 6) / 2 - 10.5 * fs, tw - 4, 0, t, '', 'c');
            back.set_pivot_point(.5, .5); l.set_pivot_point(.5, .5);
            b._name = t;
            b._enter = on => {
                back.ease({opacity: on ? 255 : 0, scale_x: on ? 1 : .7, scale_y: on ? 1 : .7, duration: on ? 200 : 240, mode: on ? E.EASE_OUT_BACK : E.EASE_OUT_QUAD});
                l.ease({scale_x: on ? 1.07 : 1, scale_y: on ? 1.07 : 1, duration: 200, mode: E.EASE_OUT_QUAD});
                this.tabColor(b, i);
            };
            return b;
        });
        if (this.clock) this.clock.visible = showClock;
        const cw = showCount ? Math.min(150 * fs, x - 34 - 170 * fs) : 0;
        x -= 14 + cw;
        this.count = this.text(p, x, h / 2 - 10.5 * fs, cw, 0, '', `color: ${c.mut};`, 'r');
        this.count.visible = showCount;
        // Clutter keeps 2 pixels free before the text, for the cursor
        this.entry = new St.Entry({can_focus: true, x: this.P(14) - 2, y: this.P(h / 2 - 20 * fs), width: this.P(x - 20), height: this.P(40 * fs), accessible_name: _('Search apps and places'),
            style: `background-color: transparent; background-gradient-direction: none; border: 0px; box-shadow: none; min-height: 0; min-width: 0; padding: 0 ${this.F(8)}; color: ${c.hi}; caret-color: ${c.b}; selection-background-color: ${c.f}; selected-color: ${c.on}; ${this.T(1.2)}`});
        p.add_actor(this.entry);
        const hint = this.hint = new St.Label({text: _('Just start typing'), style: `color: ${c.mut}; padding-left: 2px; ${this.T(1.2)}`});
        this.entry.set_hint_actor(hint);
        const fit = this.P(x - 20 - 26) / wide(hint);
        if (fit < 1) hint.style = `color: ${c.mut}; padding-left: 2px; ${this.T(1.2 * fit)}`;
        const t = this.entry.clutter_text;
        t.set_text(this.query);
        t.connect('text-changed', () => this.search());
        t.connect('key-press-event', (a, e) => this.key(e));
        this.topBox = p;
        this.topStyle = p.style;
    }

    buildLeft(p, w, h) {
        const c = this.c, fs = this.fs, D = h < 520 ? 92 : 132, z = D / 132, d = this.P(D), k = this.Z * global.ui_scale * z, cx = (w - D) / 2;
        const dial = draw(d, d, cr => {
            const o = d / 2;
            cr.arc(o, o, 50 * k, 0, 2 * Math.PI); cr.setSourceRGB(...rgb(c.card)); cr.fillPreserve(); cr.setLineWidth(k); cr.setSourceRGB(...rgb(c.hover)); cr.stroke();
            cr.setSourceRGB(...rgb(c.line)); cr.setLineWidth(1.5 * k);
            for (let i = 0; i < 60; i++) { const a = i * Math.PI / 30; cr.moveTo(o + Math.cos(a) * 55 * k, o + Math.sin(a) * 55 * k); cr.lineTo(o + Math.cos(a) * 59 * k, o + Math.sin(a) * 59 * k); cr.stroke(); }
        });
        dial.set_position(this.P(cx), this.P(16));
        p.add_actor(dial);
        this.hand = draw(d, d, cr => {
            cr.setSourceRGB(...rgb(c.b)); cr.setLineWidth(2.5 * k); cr.setLineCap(1);
            for (const a of [0, Math.PI]) { cr.newSubPath(); cr.arc(d / 2, d / 2, 63 * k, a, a + 1.11); cr.stroke(); }
        });
        this.hand.set_position(this.P(cx), this.P(16));
        this.hand.set_pivot_point(.5, .5);
        p.add_actor(this.hand);
        this.bigIc = 72 * z;
        this.big = this.box(p, cx + 30 * z, 16 + 30 * z, this.bigIc, this.bigIc);
        let y = D + 24;
        this.nm = this.text(p, 12, y, w - 24, 0, '', `color: ${c.hi}; ${this.T(1.32)}`, 'c'); y += 28 * fs;
        this.ds = this.text(p, 18, y, w - 36, 42 * fs, '', `color: ${c.mut}; ${this.T(.93)}`, 'c', 2);
        const ic = this.pinIc, more = 58 * fs + 12 + 10;      // buttons, heading and edge below it
        this.ds.visible = y + 42 * fs + 8 + more + 2 * this.pinH <= h;
        y += this.ds.visible ? 42 * fs + 8 : 6;
        this.acts = this.box(p, 12, y, w - 24, 34 * fs); this.actsW = w - 24; y += 34 * fs + 12;
        this.lt = this.text(p, 22, y, w / 2, 0, _('Pinned'), `color: ${c.mut}; ${this.T(.87)}`);
        const tip = this.text(p, w / 2, y, w / 2 - 22, 0, _('Alt + number'), `color: ${c.mut}; ${this.T(.87)}`, 'r'); y += 24 * fs;
        this.altTip = w > 235 * fs ? tip : null;
        if (!this.altTip) tip.hide();
        if (!this.altTip) this.lt.width = this.P(w - 44);
        const rh = Math.max(ic, Math.min(this.pinH, h - y - 4)), n = clamp(Math.floor((h - y - 10) / rh), 1, 9);      // a single row may have to be lower
        this.rows = [];
        for (let i = 0; i < n; i++) {
            const r = this.box(p, 12, y + i * rh, w - 24, rh);
            r.reactive = true;
            r._run = () => this.launch(r._app);
            r._ic = this.box(r, 10, (rh - ic) / 2, ic, ic);
            r._t = this.text(r, 20 + ic, rh / 2 - 10.5 * fs, w - 24 - ic - 62, 0, '', '');
            r._k = this.text(r, w - 24 - 32, rh / 2 - 9.5 * fs, 22, 0, String(i + 1), '', 'c');
            this.rows.push(r);
        }
    }

    buildPage(i, x, y, w, h, cardStyle) {
        const groups = this.groups[i], list = this.asList, names = list || i == 1 || this.names, nameH = 39 * this.fs;
        const [N, lines] = this.cols(this.W, i, names), least = this.least(names), {air, sep} = this, edge = 2 * air + 1 + this.pageH;
        const room = h - sep * (groups.length - 1) - edge * groups.length;
        const fill = Math.floor(room / Math.max(1, lines)), th = list ? least : Math.max(least, Math.min(fill, names ? nameH + 88 : 110, Math.max(least, this.full ? 999 : least * 1.15))), ch = Math.max(th, Math.min(fill, th + (list ? 4 : this.calm ? 20 : 50)));
        const total = lines * ch + edge * groups.length + sep * (groups.length - 1), scroll = total > h + 1, cw = this.gridW(this.W) / N;
        const ic = list ? this.listIc : Math.round(Math.min(72, cw * .72, names ? th - nameH - 8 : th * .72));
        const view = new St.ScrollView({x: this.P(x), y: this.P(y), width: this.P(w), height: this.P(h), visible: false, clip_to_allocation: true});      // cut off for the mouse too: scrolled-away apps must not catch clicks
        view.set_policy(St.PolicyType.NEVER, scroll ? St.PolicyType.AUTOMATIC : St.PolicyType.NEVER);
        const col = new St.BoxLayout({vertical: true, style: `spacing: ${this.F(sep)};`});
        view.add_actor(col);
        this.root.add_actor(view);
        const spare = scroll || this.calm ? 0 : Math.max(0, room - lines * ch) / groups.length;       // share what is left, so rows fill the page
        const gw = w - (scroll ? 22 : 0), tw = list ? cw - 4 : names ? cw : Math.min(cw, th);
        let top = 0;
        const at = {i, N, list, names, nameH, cw, tw, th, ch, ic, gw, edge, resEdge: 2 * air + 1 + this.headH, cardStyle, col};
        for (const g of groups) {
            const gl = Math.ceil(g.apps.length / N), gh = gl * ch + edge + spare;
            const card = new St.Widget({width: this.P(gw), height: this.P(gh), style: cardStyle});
            col.add_actor(card);
            if (!this.flat) this.heading(card, g.name, gw);
            g.apps.forEach((app, j) => { const t = this.makeTile(card, at, app, j, top); app.tile = app.wall = t; this.tiles.push(t); });
            top += gh + sep;
        }
        // the wheel moves the apps under the mouse; scrolling for the arrow keys is left alone
        view.get_vscroll_bar().get_adjustment().connect('notify::value', () => { if (this.byMouse && GLib.get_monotonic_time() - this.wheel < 1e6) this.look(); });
        view._at = at;
        view._scroll = scroll;
        return view;
    }

    heading(card, name, w) { return this.text(card, 22, this.air + (this.top ? 3 : 10), this.top ? w - 44 : this.headW - 18, 0, name, `color: ${this.calm ? this.c.mut : this.c.soft}; ${this.T(this.calm ? .87 : .95)}`); }
    makeTile(card, at, app, j, top) {
        const {N, list, names, nameH, cw, tw, th, ch, ic} = at;
        const cx = 12 + this.headW + (j % N) * cw, cy = this.air + (card === at.card ? this.headH : this.pageH) + (ch - th) / 2 + Math.floor(j / N) * ch;
        const t = new St.Widget({x: this.P(cx + (cw - tw) / 2), y: this.P(cy), width: this.P(tw), height: this.P(th) - 1, reactive: true, accessible_name: app.name});
        card.add_actor(t);
        const iy = list ? (th - 1 - ic) / 2 : names ? (th - ic - nameH - 1) / 2 : (th - ic) / 2;
        if (list) {
            // one app per line leaves room for what the app does
            const all = tw - ic - 26, w = this.single && all > 420 * this.fs ? Math.min(all * .42, 300 * this.fs) : all, ty = (th - 1) / 2 - 10.5 * this.fs;
            t._l = this.text(t, 18 + ic, ty, w, 0, '', '');
            if (w < all) { t._d = this.text(t, 18 + ic + w + 16, ty, all - w - 16, 0, '', ''); t._d.opacity = 165; }
        }
        else if (names) t._l = this.text(t, 1, iy + ic + 3, tw - 2, nameH - 4, '', this.T(.84), 'c', 2);
        if (t._l) t._l.ensure_style();
        Object.assign(t, {_run: () => this.launch(t._app), _page: at.i, _x: cx + cw / 2, _y: top + cy + th / 2, _h: th, _iy: iy});
        this.dress(t, at, app);
        return t;
    }
    // Puts an app on a tile: its picture, its name, and the height that name needs.
    dress(t, at, app) {
        if (t._app === app) return;
        const old = t._app && t.get_child_at_index(0), icon = this.icon(app, at.ic * this.Z);
        t._app = app;
        t.accessible_name = app.name;
        icon.set_position(at.list ? this.P(8) : Math.round((this.P(at.tw) - this.P(at.ic)) / 2), this.P(t._iy));
        icon.set_pivot_point(.5, .5);
        if (old) { icon.set_scale(old.scale_x, old.scale_y); old.destroy(); }
        t.insert_child_at_index(icon, 0);
        if (!t._l) return;
        t._l.text = app.name;
        if (t._d) t._d.text = app.desc;
        t._mk = null;
        if (!at.list) t.height = this.P(at.th) - 1 - (t._l.clutter_text.get_preferred_width(-1)[1] <= this.P(at.tw - 2) ? this.P((at.nameH - 4) / 2) : 0);
    }
    // While searching, the matches take the place of the page. They stand in for its tiles until the search ends.
    results(i, hits) {
        const v = this.pages[i], at = v._at, most = this.resLines(v);
        const n = Math.min(hits.length, most * at.N), key = n ? i + ':' + hits.slice(0, n).map(a => a.id).join() : '';
        if (key === this.resKey) { if (this.resTiles) this.resTiles.forEach(t => this.letters(t)); return; }
        this.resKey = key;
        this.stop('rest');
        this.rest = null;
        if (this.res) {
            const t = this._hot;
            if (t && this.res.contains(t)) { this.hover(null); this._pressed = null; }
            for (const x of this.resTiles) if (x._app.tile === x) x._app.tile = x._app.wall;
        }
        for (const p of this.pages) if (p._scroll) p.get_vscroll_bar().get_adjustment().set_value(0);
        const card = n ? this.resCard(v, at, most) : null, slots = at.slots;
        if (this.res && this.res !== card) this.res.hide();
        this.res = card;
        this.resTiles = null;
        if (!n) return;
        card._title.text = this.guess ? _('Did you mean') : _('Results');
        card.height = this.P(Math.ceil(n / at.N) * at.ch + at.resEdge);
        // A fast computer does all of them here. A slow one shows the best matches first and adds the others in small steps,
        // which typing the next letter calls off.
        const tiles = this.resTiles = [];
        this.rest = ms => {
            const end = GLib.get_monotonic_time() + ms * 1000;
            // a tile that already shows the right app costs nothing
            while (tiles.length < n && (tiles.length < 4 || (slots[tiles.length] || {})._app === hits[tiles.length] || GLib.get_monotonic_time() < end)) {
                const j = tiles.length, a = hits[j], t = slots[j] || (slots[j] = this.makeTile(card, at, a, j, 0));
                this.dress(t, at, a);
                this.letters(t);
                a.tile = t;
                tiles.push(t);
                this.mark(t);
                t.show();
            }
            if (tiles.length == n) this.rest = null;
            return !!this.rest;
        };
        this.rest(this.inSteps ? 2 : 16);
        for (let j = tiles.length; j < slots.length; j++) slots[j].hide();
        card.show();
        if (this.rest) this.timers.rest = GLib.timeout_add(GLib.PRIORITY_DEFAULT_IDLE, 25, () => {
            if (this.rest && this.rest(12)) return GLib.SOURCE_CONTINUE;
            delete this.timers.rest;
            this.look();
            return GLib.SOURCE_REMOVE;
        });
    }

    // How many lines of results there is room for
    resLines(v) { return Math.max(1, Math.floor((this.U(v.height) - v._at.resEdge) / v._at.ch)); }
    // Colours the letters that match, except on Detailed's chosen app, which has that colour behind it.
    // Clutter leaves out a colour that starts with the first letter, so a character without width goes before it.
    letters(t) {
        if (!t._l) return;
        const k = (this.calm || t._state != 2) && found(t._app.name, this.sought), e = x => GLib.markup_escape_text(x, -1);
        const m = k ? `${e(k[0]) || '\u200b'}<span foreground="${this.c.b}">${e(k[1])}</span>${e(k[2])}` : e(t._app.name);
        if (t._mk !== m) t._l.clutter_text.set_markup(t._mk = m);
    }
    // The card with the results and its tiles stay from one letter to the next, and only what differs changes: making them
    // anew is what costs a slow computer the most.
    resCard(v, at, most) {
        if (at.card) return at.card;
        const card = at.card = new St.Widget({visible: false, width: this.P(at.gw), height: this.P(most * at.ch + at.resEdge), style: at.cardStyle + (this.calm ? '' : `border: 1px solid ${this.c.b};`)});
        card.set_position(v.x, v.y);
        this.root.insert_child_above(card, v);
        card._title = this.heading(card, '', at.gw);
        at.slots = [];
        return card;
    }
    // Everything that was left for later
    finish() {
        if (!this.todo || !this.todo.length) return;
        this.stop('todo');
        for (const f of this.todo.splice(0)) f();
    }
    // A few tiles ahead of the first search
    warm() {
        const v = this.pages[0], at = v._at;
        const card = this.resCard(v, at, this.resLines(v));
        for (let j = at.slots.length; j < Math.min(12, at.N * 2, this.apps.length); j++) { at.slots[j] = this.makeTile(card, at, this.apps[j], j, 0); at.slots[j].hide(); }
    }
    // After closing, a long list of results isn't kept
    trim() {
        for (const p of this.pages) for (const t of (p._at.slots || []).splice(24)) { t._app = t._run = t._l = t._d = null; t.destroy(); }
    }

    buildBottom(p, w) {
        const c = this.c, fs = this.fs, h = this.botH, radius = `border-radius: ${this.F(this.q)};`;
        let r = w - 9;
        for (const [icon, name, run] of [['xsi-shutdown', _('Shut Down'), () => this.a.power()], ['xsi-log-out', _('Log Out'), () => this.a.logout()], ['xsi-lock-screen', _('Lock Screen'), () => this.a.lock()]]) {
            r -= 38;
            const st = `border-radius: ${this.F(this.a.corners == 'square' ? 2 : 19)}; background-color: `;
            const b = this.hot(this.box(p, r, (h - 38) / 2, 38, 38, null, {accessible_name: name}), run, st + (this.calm ? 'transparent' : c.raised) + ';', st + (icon == 'xsi-shutdown' ? mix(c.raised, c.red, .22) : c.hover) + ';');
            this.sweep(b, 38, this.symbol(b, icon, 18, 38, 38, this.calm ? c.mut : icon == 'xsi-shutdown' ? c.red : c.soft), icon == 'xsi-shutdown' ? c.red : c.b, {'xsi-lock-screen': 'hop', 'xsi-log-out': 'slide', 'xsi-shutdown': 'spin'}[icon]);
            b._tip = name; b._up = true;
            r -= 6;
        }
        this.placeEnd = this.P(r);
        this.places = [];
        const ph = 34 * fs;
        const make = (name, icon, run) => {
            const l = new St.Label({text: name, style: this.T(.93) + (this.calm ? ` color: ${c.soft};` : '')});
            l.clutter_text.ellipsize = Pango.EllipsizeMode.END;
            const b = this.hot(this.box(p, 9, (h - ph) / 2, 10, ph, null, {accessible_name: name}), run, radius, radius + `background-color: ${c.hover};`);
            b.add_actor(l);
            const tw = Math.min(wide(l), this.P(170));
            l.set_position(this.P(32), this.P(ph / 2 - 9.5 * fs));
            l.width = tw + 1;
            b.width = tw + this.P(40);
            this.symbol(b, icon, this.calm ? 16 : 18, 36, ph, this.calm ? c.mut : c.b);
            b._l = l;
            return b;
        };
        const dirs = ['DOCUMENTS', 'MUSIC', 'PICTURES', 'VIDEOS'].map(d => GLib.get_user_special_dir(GLib.UserDirectory['DIRECTORY_' + d]));
        for (const place of [...Main.placesManager.getDefaultPlaces(), ...Main.placesManager.getBookmarks()]) {
            if (place.id == 'special:home' || place.id == 'special:computer' || place.id == 'special:network') continue;
            if (!this.a.allFolders && dirs.some(d => d && place.idDecoded == 'bookmark:file://' + d)) continue;
            const b = make(place.name, 'xsi-folder', () => { this.a.close(); place.launch({timestamp: global.get_current_time()}); });
            b._place = place;
            b._n = plain(place.name); b._name = place.name;
            this.places.push(b);
        }
        // lists the folders that don't fit
        this.moreBtn = make(this.moreText(Math.max(2, this.places.length)), 'xsi-view-more', () => {
            const [x, y] = this.moreBtn.get_transformed_position();
            this.popup(this.others.map(b => [b._name, 'xsi-folder', b._run]), [x, y - this.P(4)], 0, true);
        });
        this.layPlaces([]);
    }
    // Translators: the button for the folders that don't fit, for example "3 more"
    moreText(n) { return ngettext('%d more', '%d more', n).format(n); }
    // Folders in a row as far as they fit, the found ones first, so all of them can be searched.
    layPlaces(found) {
        const all = [...found, ...this.places.filter(b => !found.includes(b))], gap = this.P(2), start = this.P(this.calm ? 0 : 9);
        const fit = end => { let x = start, n = 0; while (n < all.length && x + all[n].width <= end) x += all[n++].width + gap; return n; };
        let n = fit(this.placeEnd), x = start;
        if (n < all.length) n = fit(this.placeEnd - gap - this.moreBtn.width);
        all.forEach((b, i) => { b.visible = i < n; if (i < n) { b.x = x; x += b.width + gap; } });
        this.others = all.slice(n);
        this.moreBtn.x = x;
        this.moreBtn.visible = n < all.length;
        this.moreBtn._l.text = this.moreBtn.accessible_name = this.moreText(all.length - n);
    }

    // ---- resizing: drag an edge or corner, double-click it for the automatic size
    buildGrips() {
        if (this.full) return;
        const {W, H} = this, side = this.a.orientation, t = 9, k = 22, ends = side == St.Side.BOTTOM ? 'n' : side == St.Side.TOP ? 's' : 'ns';
        const add = (g, x, y, w, h) => { const b = this.box(this.root, x, y, w, h, null, {reactive: true}); b._grip = g; };
        add('w', 0, 0, t, H); add('e', W - t, 0, t, H);
        for (const v of ends) { const y = v == 'n' ? 0 : H; add(v, 0, y ? H - t : 0, W, t); add(v + 'w', 0, y ? H - k : 0, k, k); add(v + 'e', W - k, y ? H - k : 0, k, k); }
    }
    cursor(g) {
        if (!g) { if (this._cur) global.unset_cursor(); this._cur = null; return; }
        this._cur = g;
        global.set_cursor(Cinnamon.Cursor['RESIZE_' + [...g].map(x => ({n: 'TOP', s: 'BOTTOM', e: 'RIGHT', w: 'LEFT'})[x]).join('_')]);
    }
    dragStart(g, [x, y]) {
        const o = new St.Widget({style: `border: 2px solid ${this.c.b}; border-radius: ${this.F(this.R + 8)}; background-color: ${fade(this.c.f, .18)};`});
        const l = new St.Label({style: `background-color: ${this.c.f}; color: ${this.c.on}; border-radius: ${this.F(this.q)}; padding: 6px 14px; ${this.T(1.2)}`});
        this.a.shade.add_actor(o); this.a.shade.add_actor(l);
        this.follow({g, x, y, o, l, W: this.W, H: this.H, to: at => this.dragTo(at), end: keep => this.dragEnd(keep)}, [x, y]);
    }
    // Follows the mouse until the button is let go, or Esc calls it off.
    follow(d, from) {
        this.drag = d;
        // Listens on the whole screen: right after something new appears, events can miss the menu for a moment.
        d.id = global.stage.connect('captured-event', (s, e) => {
            const t = e.type(), at = e.get_coords();
            if (t == Clutter.EventType.KEY_PRESS && e.get_key_symbol() == Clutter.KEY_Escape) d.end(false);
            else if (t == Clutter.EventType.BUTTON_RELEASE) { d.to(at); d.end(true); }
            else if (t == Clutter.EventType.MOTION) { if (e.get_state() & Clutter.ModifierType.BUTTON1_MASK) d.to(at); else d.end(true); }
            return Clutter.EVENT_STOP;
        });
        d.to(from);
    }
    dragTo([x, y]) {
        const d = this.drag, m = this.mon, k = this.Z * global.ui_scale, mid = this.a.orientation == St.Side.LEFT || this.a.orientation == St.Side.RIGHT ? 2 : 1;
        // the window stays centred on the panel, so both sides move together
        if (/[ew]/.test(d.g)) d.W = clamp(this.W + 2 * (x - d.x) / k * (d.g.includes('e') ? 1 : -1), LEAST[0], (m.width - 24 * global.ui_scale) / k);
        if (/[ns]/.test(d.g)) d.H = clamp(this.H + mid * (y - d.y) / k * (d.g.includes('s') ? 1 : -1), LEAST[1], (m.height - (this.panelH + 16) * global.ui_scale) / k);
        const w = this.P(d.W), h = this.P(d.H), rx = this.root.x + (this.root.width - w) / 2, side = this.a.orientation;
        const ry = side == St.Side.BOTTOM ? this.root.y + this.root.height - h : side == St.Side.TOP ? this.root.y : this.root.y + (this.root.height - h) / 2;
        d.o.set_position(Math.round(rx), Math.round(ry)); d.o.set_size(w, h);
        d.l.text = `${Math.round(d.W)} × ${Math.round(d.H)}`;
        d.l.set_position(Math.round(rx + (w - d.l.get_preferred_width(-1)[1]) / 2), Math.round(ry + h / 2));
    }
    dragEnd(keep) {
        const d = this.drag;
        this.drag = null;
        global.stage.disconnect(d.id);
        d.o.destroy(); d.l.destroy();
        this.cursor(null);
        if (keep && Math.abs(d.W - this.W) + Math.abs(d.H - this.H) > 6) this.a.resize(Math.round(d.W), Math.round(d.H));
    }

    // ---- pinning: drag an app from the list to the pinned ones, a line shows where it goes
    carry(t, at) {
        const a = t._app, add = w => { this.a.shade.add_actor(w); return w; };
        this._pressed = null;
        this.finish();      // all the pinned apps have to be there
        this.hover(null);
        this.tip.hide();
        t.opacity = 90;
        const zone = add(new St.Widget()), line = add(new St.Widget({visible: false, style: `background-color: ${this.c.b}; border-radius: ${this.F(2)};`})), pic = add(this.icon(a, this.ic * this.Z));
        const [x, y] = this.left.get_transformed_position(), o = this.calm ? this.P(6) : 0;      // Calm has no card, so the outline keeps clear of the text
        zone.set_position(Math.round(x) - o, Math.round(y) - o); zone.set_size(this.left.width + 2 * o, this.left.height + 2 * o);
        this.follow({a, t, zone, line, pic, shown: this.rows.map(r => r._app).filter(Boolean), to: p => this.carryTo(p), end: keep => this.carryEnd(keep)}, at);
    }
    carryTo([x, y]) {
        const d = this.drag, z = d.zone, half = this.P(this.ic) / 2, r = this.rows[0], [rx, ry] = r.get_transformed_position(), n = d.shown.length;
        d.pic.set_position(Math.round(x - half), Math.round(y - half));
        const over = x >= z.x && x < z.x + z.width && y >= z.y && y < z.y + z.height;
        if (d.over !== over) {
            d.over = d.line.visible = over;
            z.style = `border: 2px solid ${over ? this.c.b : fade(this.c.b, .4)}; border-radius: ${this.F(this.R)}; ${over ? `background-color: ${fade(this.c.f, .12)};` : ''}`;
        }
        // in a full list the last place is the one of the last app, otherwise the new one would be out of sight
        d.k = clamp(Math.round((y - ry) / r.height), 0, n == this.rows.length && !d.shown.includes(d.a) ? n - 1 : n);
        const h = Math.max(2, this.P(3));
        d.line.set_position(Math.round(rx) + this.P(8), Math.round(ry + d.k * r.height - h / 2)); d.line.set_size(r.width - 2 * this.P(8), h);
    }
    carryEnd(keep) {
        const {a, t, id, zone, line, pic, shown, over, k} = this.drag;
        this.drag = null;
        global.stage.disconnect(id);
        for (const w of [zone, line, pic]) w.destroy();
        t.opacity = 255;
        if (keep && over) this.pinAt(a, shown, k);
        this.look();
    }
    // Pins an app before the k-th of those shown, or moves it there. Pinned apps there is no room for keep their order.
    pinAt(a, shown, k) {
        const was = AppFavorites.getAppFavorites().getFavorites().map(f => f.get_id()), ids = was.filter(i => i != a.id);
        const rest = shown.filter(x => x !== a), at = k - (shown.slice(0, k).includes(a) ? 1 : 0);
        ids.splice(at < rest.length ? ids.indexOf(rest[at].id) : rest.length ? ids.indexOf(rest[rest.length - 1].id) + 1 : 0, 0, a.id);
        if (ids.join() != was.join()) global.settings.set_strv('favorite-apps', ids);      // in one go: the list is redrawn once
    }

    // ---- live background: only while the menu is open and nothing is typed
    startLive() {
        const kind = this.a.live;
        if (kind == 'off' || this.timers.live || !Main.animations_enabled) return;
        if (this.live) { this.live.show(); this.resume(); return; }       // kept from the last time, so opening doesn't wait for it
        const c = this.c, w = this.root.width, h = this.root.height, L = this.live = new St.Widget({width: w, height: h});
        this.root.insert_child_at_index(L, 0);
        const R = (a, b) => a + (b - a) * Math.random();
        let step;
        if (kind == 'drift') {
            const dots = [];
            for (let i = 0; i < 36; i++) {
                const s = this.P(R(4, 11)), d = new St.Widget({width: s, height: s, style: `background-color: ${c.b}; border-radius: ${s}px;`});
                L.add_actor(d);
                dots.push([d, R(0, w), R(0, h), R(80, 160), R(60, 130), R(.12, .35), R(0, 6.3)]);
            }
            step = t => dots.forEach(([d, x, y, ax, ay, v, p]) => { d.set_position(clamp(x + ax * Math.sin(t * v + p), 14, w - 25), clamp(y + ay * Math.cos(t * v * .8 + p), 14, h - 25)); d.opacity = 130 + 110 * Math.sin(t * v * 1.7 + p); });
        } else if (kind == 'glow') {
            // One glow glides after the mouse, a fainter one drifts. Each is shown through a few strips
            // that follow the rounded corners, since the window itself is only cut off as a rectangle.
            const Cairo = imports.cairo, n = 96, r = this.full ? 0 : this.P(this.R + 8), strips = [];
            const strip = (x, y, sw, sh) => { const b = new St.Widget({x, y, width: sw, height: sh, clip_to_allocation: true}); L.add_actor(b); strips.push([b, x, y]); };
            const cuts = [0, .015, .04, .075, .12, .17, .23, .31, .41, .55, .74, 1].map(k => Math.round(k * r));
            for (let k = 0; k < cuts.length - 1 && r; k++) {
                const y = cuts[k], sh = cuts[k + 1] - y, x = Math.ceil(r - Math.sqrt(r * r - (r - y) * (r - y)));
                if (sh > 0) { strip(x, y, w - 2 * x, sh); strip(x, h - y - sh, w - 2 * x, sh); }
            }
            strip(0, r, w, h - 2 * r);
            const glow = (col, al, size) => {
                const all = strips.map(([b, x, y]) => {
                    const a = draw(n, n, cr => { const g = new Cairo.RadialGradient(n / 2, n / 2, 0, n / 2, n / 2, n / 2), k = rgb(col); g.addColorStopRGBA(0, ...k, al); g.addColorStopRGBA(.5, ...k, al * .36); g.addColorStopRGBA(1, ...k, 0); cr.setSource(g); cr.paint(); });
                    a.set_scale(size / n, size / n);
                    b.add_actor(a);
                    return [a, x + size / 2, y + size / 2];
                });
                return (x, y) => all.forEach(([a, ox, oy]) => a.set_position(x - ox, y - oy));
            };
            const drift = glow(c.f, .4, w * .6), near = glow(c.b, .55, Math.min(w, h) * .75);
            const mouse = () => { const [x, y] = global.get_pointer(); return [clamp(x - this.root.x, 0, w), clamp(y - this.root.y, 0, h)]; };
            let [x, y] = mouse(), n4 = 0;
            this.glowHome = () => { [x, y] = mouse(); near(x, y); };      // starts at the mouse
            this.glowAt = () => [x, y];
            step = t => {
                const [mx, my] = mouse(), dx = mx - x, dy = my - y;
                if (Math.abs(dx) + Math.abs(dy) > 1) { x += dx * .13; y += dy * .13; near(x, y); }
                if (n4++ % 4 == 0) drift(w * (.5 - .2 * Math.sin(t * .09)), h * (.5 - .15 * Math.cos(t * .12)));
            };
        } else {
            // drawn at half size and scaled up: a quarter of the memory
            const n = Math.round(Math.min(w, 2000) * .5), cx = w * .62, cy = h * .58, turn = [];
            const ring = (speed, paint) => { const a = draw(n, n, cr => { cr.translate(n / 2, n / 2); cr.scale(n / 1000, n / 1000); paint(cr); }); a.set_pivot_point(.5, .5); a.set_scale(2, 2); a.set_position(cx - n / 2, cy - n / 2); L.add_actor(a); turn.push([a, speed]); };
            const arc = (cr, r, lw, col, al, from, to, dash) => { cr.newSubPath(); cr.setDash(dash || [], 0); cr.setLineWidth(lw); cr.setSourceRGBA(...rgb(col), al); cr.arc(0, 0, r, from, to); cr.stroke(); };
            ring(5, cr => { arc(cr, 170, 2, c.b, .9, 0, 2.2); arc(cr, 215, 1, c.line, .7, 0, 6.29); arc(cr, 310, 2, c.b, .8, 2, 4.2); arc(cr, 455, 2, c.b, .7, 4.5, 5.6); });
            ring(-2.5, cr => { arc(cr, 130, 5, c.line, .5, 0, 6.29, [1, 5]); arc(cr, 265, 7, c.line, .45, 0, 6.29, [1, 7]); arc(cr, 380, 1, c.line, .6, 0, 6.29); arc(cr, 490, 6, c.line, .4, 0, 6.29, [1, 10]); });
            step = t => turn.forEach(([a, v]) => { a.rotation_angle_z = (t * v) % 360; });
        }
        const born = GLib.get_monotonic_time();
        let lost = 0, held = 0;
        const dim = L.opacity = this.calm ? 100 : 255;
        const go = () => {
            const now = GLib.get_monotonic_time();
            if (this.query) { if (!held) { held = now; L.opacity = dim * .35; } return GLib.SOURCE_CONTINUE; }
            if (held) { lost += now - held; held = 0; L.opacity = dim; }
            step((now - born - lost) / 1e6 + 40);
            return GLib.SOURCE_CONTINUE;
        };
        let rest = 0;
        this.pause = () => { rest = GLib.get_monotonic_time(); };
        this.resume = () => {
            if (rest) lost += GLib.get_monotonic_time() - rest;
            rest = 0;
            if (kind == 'glow') this.glowHome();
            go();
            this.timers.live = GLib.timeout_add(GLib.PRIORITY_DEFAULT_IDLE, kind == 'glow' ? 16 : 33, go);
        };
        this.resume();
    }

    // Plays the opening or closing movement, then calls done.
    // `turn`: the menu was still closing, so go back from where it is instead of starting again.
    play(opening, done, turn) {
        const kind = this.a.animation, r = this.root, E = Clutter.AnimationMode, away = {opacity: opening ? 140 : 0}, home = {opacity: 255};
        r.remove_all_transitions();
        if (kind == 'off' || !Main.animations_enabled || !this.a.keepsUp(opening)) { r.set({opacity: 255, translation_y: 0, scale_x: 1, scale_y: 1}); if (done) done(); return; }
        const side = this.a.orientation, dir = side == St.Side.TOP ? -1 : 1;
        // beside a visible taskbar it comes from the other side, so it never slides over the taskbar
        if (kind == 'slide') { away.translation_y = this.full && this.a.bar ? -dir * this.P(24) : dir * this.P(this.full ? 40 : 28); home.translation_y = 0; }
        if (kind == 'zoom') { r.set_pivot_point(.5, this.full ? .5 : dir > 0 ? 1 : 0); away.scale_x = away.scale_y = .93; home.scale_x = home.scale_y = 1; }
        if (opening && !turn) r.set(away);
        let frames = 0;
        r.ease(Object.assign({duration: turn ? 80 : opening ? 120 : 80, mode: opening ? E.EASE_OUT_CUBIC : E.EASE_IN_QUAD, onComplete: () => { if (opening && !turn) this.a.watched(frames); if (done) done(); }}, opening ? home : away));
        const run = opening && !turn && r.get_transition('opacity');
        if (run) run.connect('new-frame', () => { frames++; });
    }
    opened(first, turn) {
        this._at = global.get_pointer().slice(0, 2).join();
        this.quiet = false;
        this.tick();
        if (!this.calm && !this.beat) this.beat = this.a.wallClock.connect('notify::clock', () => this.tick());
        this.entry.clutter_text.grab_key_focus();
        this.search();
        this.startLive();
        if (!first) { this.look(); return; }
        this.byMouse = null;
        this.play(true, () => this.look(), turn);
        if (turn || this.calm || this.a.slow) return;
        this.photo.remove_all_transitions();
        this.photo.set_scale(.55, .55);
        this.photo.ease({scale_x: 1, scale_y: 1, duration: 600, mode: Clutter.AnimationMode.EASE_OUT_BACK});
        this.arc.remove_all_transitions();
        this.arc.rotation_angle_z = this.spin - 200;
        this.arc.ease({rotation_angle_z: this.spin, duration: 1100, mode: Clutter.AnimationMode.EASE_OUT_CUBIC});
    }
    closed() {
        if (this.drag) this.drag.end(false);
        if (this.live) { this.pause(); this.live.hide(); }
        this.closePanel(); this.closeMenu(); this.hover(null);
        for (const k in this.timers) GLib.source_remove(this.timers[k]);
        this.timers = {};
        if (this.beat) { this.a.wallClock.disconnect(this.beat); this.beat = 0; }
    }
    tick() {
        if (this.calm) return;
        const w = this.a.wallClock;
        this.clock.text = w.get_clock_for_format(this.a.clock24 ? '%H:%M' : '%l:%M').trim();
        this.date.text = w.get_clock_for_format(this.lw < 285 * this.fs ? '%a %-d %B' : '%A %-d %B');
    }
    destroy() {
        this.closed();
        // The script engine can hold on to an old menu for a while, so leave nothing in it to hold.
        const empty = a => { for (const k of a.get_children()) empty(k); for (const k of ['_run', '_enter', '_app', '_l', '_d', '_ic', '_t', '_k', '_label', '_place', '_slide']) if (a[k]) a[k] = null; };
        if (this.resTiles) for (const t of this.resTiles) t._app.tile = t._app.wall;
        for (const t of this.tiles) if (t._app.wall === t) t._app.tile = t._app.wall = null;
        empty(this.root);
        this.root.destroy();
        for (const k of Object.keys(this)) this[k] = null;
    }

    // ---- searching and picking
    go(i) {
        this.page = i;
        this.show(i);
        this.look();
        if (!this.calm || this.query || this.list.includes(this.sel)) return;
        const first = this.home(), t = this.list.length ? null : this.tiles.find(x => x._page == i);
        if (first) this.pick(t ? t._app : first);
    }
    tabColor(b, j) { b._label.style = `text-align: center; color: ${j == this.shown || b === this._hot ? this.c.hi : this.c.mut};`; }
    show(i) {
        this.shown = i;
        this.results(i, this.hits || []);
        if (this.dimmed) this.list = this.hits.slice(0, this.resLines(this.pages[i]) * this.pages[i]._at.N);
        const c = this.c;
        this.pages.forEach((p, j) => { p.visible = j == i && !this.dimmed; });
        this.tabs.forEach((b, j) => {
            b.style = `border-radius: ${this.F(Math.max(1, this.q - 2))}; ${j == i && !this.calm ? `background-color: ${c.pick};` : ''}`;
            this.tabColor(b, j);
        });
        this.tip.hide();
    }
    search() {
        const s = plain(this.entry.get_text().trim()), c = this.c, fav = AppFavorites.getAppFavorites();
        this.query = this.entry.get_text();
        this.look();
        // On a slow computer the first picture has the best matches only; the rest follows a moment later, unless more is typed.
        // Whatever is dropped then is done again by the next letter.
        const began = GLib.get_monotonic_time(), slow = this.inSteps = this.a.isOpen && !!s && (this.a.slow || this.heavy), todo = this.todo = [], soon = f => { if (slow) todo.push(f); else f(); };
        this.stop('todo');
        if (slow) this.timers.todo = GLib.timeout_add(GLib.PRIORITY_DEFAULT_IDLE, 25, () => { delete this.timers.todo; this.finish(); return GLib.SOURCE_REMOVE; });
        const find = f => this.apps.map(a => [f(a), a]).filter(x => x[0] > 0).sort((x, y) => y[0] - x[0]).map(x => x[1]);
        let hits = s ? find(a => score(a, s, fav.isFavorite(a.id))) : [];
        this.guess = !!s && !hits.length && !this.places.some(b => b._n.includes(s));
        if (this.guess) hits = find(a => near(a, s));
        this.dimmed = !!s;
        this.sought = s;
        const inBar = this.placeHits = s ? this.places.filter(b => b._n.includes(s)) : [];
        // The pinned apps on the left stay during a search. Results are shown once, on the right.
        const by = new Map(this.apps.map(a => [a.id, a]));
        const left = this.list = fav.getFavorites().map(f => by.get(f.get_id())).filter(Boolean).slice(0, this.rows.length);
        if (this.altTip) this.altTip.visible = !s;
        soon(() => {
            for (const b of this.places) { const m = inBar.includes(b); b.opacity = s && !m ? 77 : 255; b.style = m ? b._over : b._base; }
            this.layPlaces(inBar);
        });
        const sys = s ? hits.filter(a => a.wall._page == 1).length : 0, n = s ? hits.length : 0;
        this.tabs.forEach((b, i) => { const k = i ? sys : n - sys; if (b._n !== k) b._label.clutter_text.set_markup(GLib.markup_escape_text(b._name, -1) + (k ? `  <span foreground="${c.b}">${k}</span>` : '')); b._n = k; });
        const ph = this.placeHits.length;
        const apps = ngettext('%d app', '%d apps', n).format(n), places = ngettext('%d place', '%d places', ph).format(ph);
        // Translators: how many apps and how many places were found, for example "3 apps, 1 place"
        this.count.text = !s ? '' : ph ? _('%s, %s').format(apps, places) : apps;
        soon(() => { this.topBox.style = s && !this.calm ? this.topStyle.replace(`solid ${c.hover}`, `solid ${c.b}`) : this.topStyle; });
        this.hits = s ? hits : [];
        if (this.none) { this.none.destroy(); this.none = null; }
        this.show(n ? hits[0].wall._page : this.page);
        const fill = (r, i) => {
            const a = left[i];
            r.visible = !!a;
            if (r._app !== a) { r._ic.destroy_all_children(); if (a) r._ic.add_actor(this.icon(a, this.pinIc * this.Z)); }
            r._app = a;
            if (!a) return;
            if (r._k) r._k.visible = !s;
            const name = GLib.markup_escape_text(a.name, -1);
            if (r._was !== name) r._t.clutter_text.set_markup(r._was = name);
            this.row(r);
        };
        const top = slow ? 4 : this.rows.length;
        this.rows.slice(0, top).forEach(fill);
        if (slow) soon(() => {
            this.rows.slice(top).forEach((r, i) => fill(r, i + top));
            if (this.res) this.look();
            if (!this.calm && this.sel) this.pane(this.sel);
        });
        // fast computers need 1 or 2 ms here
        const took = GLib.get_monotonic_time() - began;
        if (s) this.heavy = took > 8000 || this.heavy && took > 3000;
        const pick = this.home();
        if (pick) { this.pick(pick); return; }
        // nothing found: say so, and don't leave the last app standing there
        const here = this.placeHits[0];
        this.sel = null;
        this.light(null);
        const [x, w] = [this.U(this.pages[0].x), this.U(this.pages[0].width)], b = this.none = this.box(this.root, x, this.pad + this.topH + this.gap + 60, w, 70 * this.fs);
        this.text(b, 0, 0, w, 0, here ? here._name : _('Nothing found'), `color: ${c.hi}; ${this.T(1.3)}`, 'c');
        this.text(b, 0, 32 * this.fs, w, 0, here ? _('Press Enter to open this folder') : _('Try another word'), `color: ${c.mut};`, 'c');
        if (this.calm) return;
        this._paned = null;
        this.big.destroy_all_children(); this.acts.destroy_all_children();
        this.symbol(this.big, here ? 'xsi-folder' : 'xsi-edit-find', this.bigIc * .6, this.bigIc, this.bigIc, here ? c.b : c.mut);
        this.nm.text = this.ds.text = '';
    }
    mark(t) {
        const on = this.lit === t._app && !((this.calm || this.dimmed) && this.spot == 'row'), state = on ? 2 : t._hov ? 1 : 0;
        if (t._state === state) return;
        t._state = state;
        const c = this.c, r = `border-radius: ${this.F(this.q + 2)};`;
        if (this.calm) t.style = state ? `${r} background-color: ${state == 2 ? c.hover : fade(c.hover, .5)}; color: ${c.hi};` : null;
        else t.style = state == 2 ? `${r} background-color: ${c.f}; border: ${Math.max(1, Math.round(1.5 * this.Z))}px solid ${c.b}; color: ${c.on};` : state ? `${r} background-color: ${c.hover};` : null;
        t.get_child_at_index(0).set_scale(on ? 1.08 : 1, on ? 1.08 : 1);
        if (t._mk) this.letters(t);
    }
    row(r) {
        const a = r._app, c = this.c, on = a && a === this.lit && !((this.calm || this.dimmed) && this.spot == 'tile');
        if (!a) return;
        r.style = `border-radius: ${this.F(this.q)}; ${!on ? '' : this.calm ? `background-color: ${c.hover}; color: ${c.hi};` : `background-color: ${c.f}; color: ${c.on};`}`;
        if (r._k) r._k.style = `text-align: center; ${this.T(.85)} border: 1px solid ${on ? 'rgba(255,255,255,0.3)' : c.line}; border-radius: ${this.F(Math.min(5, this.q))}; color: ${on ? c.on : c.mut};`;
    }
    // The highlighted app. It follows the mouse at once, while the left pane may still show the app before.
    // The app Enter starts when nothing else was chosen: the best match, the first pinned app, or without those the first app.
    home() {
        const s = this.query.trim();
        this.spot = !this.dimmed && this.list.length ? 'row' : 'tile';
        return this.list[0] || (!s && this.apps[0]) || null;
    }
    light(a) {
        if (this.quiet) a = null;
        const old = this.lit;
        this.lit = a;
        for (const x of [old, a]) if (x && x.tile) this.mark(x.tile);
        for (const r of this.rows) if (r._app && (r._app === old || r._app === a)) this.row(r);
    }
    pick(a, how) {
        this.sel = a;
        if (how == 'key') this.spot = 'tile';
        this.light(a);
        if (!this.calm && !(this.inSteps && this.todo.length && !how)) this.pane(a);
        if (how == 'key') this.reveal(a.tile);
        if (how != 'mouse') this.tip.hide();
        if (how == 'key' && a.tile._page == this.shown && (!a.tile._l || a.tile._l.clutter_text.get_layout().is_ellipsized())) this.showTip(a.tile, a.name);
    }
    // The big picture and details of the Detailed look
    pane(a) {
        if (this._paned !== a || !this.big.get_n_children()) {
            this._paned = a;
            this.big.destroy_all_children();
            this.big.add_actor(this.icon(a, this.bigIc * this.Z));
            this.nm.text = a.name;
            this.ds.text = a.desc;
            this.turn += 60;
            this.hand.ease({rotation_angle_z: this.turn, duration: 250, mode: Clutter.AnimationMode.EASE_OUT_QUAD});
            this.buildActions(a);
        }
    }
    buildActions(a) {
        this.acts.destroy_all_children();
        const c = this.c, info = a.app.get_app_info(), all = [[_('Open'), () => this.launch(a)]];
        for (const id of info ? info.list_actions().slice(0, 2) : []) { const n = info.get_action_name(id); all.push([n.replace(/^(Open )?(a )?New /i, '+ '), () => { this.a.close(); info.launch_action(id, global.create_app_launch_context()); }]); }
        const items = [];
        let used = 0;
        all.forEach(([n, run], i) => {
            const st = `border-radius: ${this.F(this.q)}; ${this.T(.86)} background-color: `;
            const l = new St.Label({text: n, style: `color: ${i ? c.tx : c.on};`}), b = this.hot(new St.Widget({height: this.P(34 * this.fs), accessible_name: n}), run, st + (i ? c.hover : c.f) + ';', st + (i ? c.raised : c.f) + ';');
            b.add_actor(l); this.acts.add_actor(b);
            const w = wide(l) + this.P(20);
            if (used + w > this.P(this.actsW)) { b.destroy(); return; }
            l.set_position(this.P(10), Math.round((b.height - l.get_preferred_height(-1)[1]) / 2));
            b.width = w; b.x = used; used += w + this.P(5);
            items.push(b);
        });
        const off = Math.round((this.P(this.actsW) - used + this.P(5)) / 2);
        items.forEach(b => { b.x += off; });
    }
    reveal(t) {
        const v = this.pages[t._page];
        if (!v._scroll) return;
        const adj = v.get_vscroll_bar().get_adjustment(), top = this.P(t._y - t._h / 2) - 10, end = this.P(t._y + t._h / 2) + 10;
        if (adj.value > top) adj.set_value(Math.max(0, top)); else if (adj.value + adj.page_size < end) adj.set_value(end - adj.page_size);
    }
    showTip(t, s) {
        this.tip.text = s;
        this.tip.show();
        const [x, y] = t.get_transformed_position(), [rx, ry] = this.root.get_transformed_position(), w = wide(this.tip), h = this.tip.get_preferred_height(-1)[1];
        const below = y - ry + t.height + 4;
        this.tip.set_position(Math.round(clamp(x - rx + t.width / 2 - w / 2, 8, this.root.width - w - 8)), Math.round(t._up || below + h > this.root.height ? y - ry - h - 4 : below));
        this.root.set_child_above_sibling(this.tip, null);
    }
    near(key) {
        const c = this.sel && this.sel.tile, vert = key == Clutter.KEY_Up || key == Clutter.KEY_Down, d = key == Clutter.KEY_Up || key == Clutter.KEY_Left ? -1 : 1;
        const here = this.tiles.filter(t => t._page == this.shown);
        if (!c || c._page != this.shown) { if (here[0]) this.pick(here[0]._app, 'key'); return; }
        let best = null, bs = 1e9;
        for (const t of here) {
            const dx = t._x - c._x, dy = t._y - c._y, m = (vert ? dy : dx) * d, o = Math.abs(vert ? dx : dy);
            if (m > 4 && (vert || o < c._h / 2) && m + o * 3 < bs) { bs = m + o * 3; best = t; }
        }
        if (best) this.pick(best._app, 'key');
    }
    key(e) {
        const k = e.get_key_symbol(), st = e.get_state(), ctrl = st & Clutter.ModifierType.CONTROL_MASK, alt = st & Clutter.ModifierType.MOD1_MASK, s = this.query.trim();
        const K = Clutter;
        // the keys take over: the mouse's highlight goes until it moves again
        this.byMouse = this.quiet = false;
        if (this._hot) this.hover(null); else if (this.lit !== this.sel) this.light(this.sel);
        if (ctrl) {
            const d = [K.KEY_plus, K.KEY_equal, K.KEY_KP_Add].includes(k) ? 1 : [K.KEY_minus, K.KEY_KP_Subtract].includes(k) ? -1 : 0;
            if (d) { this.a.size(d); return Clutter.EVENT_STOP; }
            if (k == K.KEY_0 || k == K.KEY_KP_0) { this.a.change('textSize', 100); return Clutter.EVENT_STOP; }
        }
        if (alt) this.finish();
        if (alt && k >= K.KEY_1 && k <= K.KEY_9) { const a = this.list[k - K.KEY_1]; if (a) this.launch(a); return Clutter.EVENT_STOP; }
        if (k == K.KEY_Escape) {
            if (this.menu) this.closeMenu(); else if (this.panel) this.closePanel(); else if (this.query) this.entry.set_text(''); else this.a.close();
            return Clutter.EVENT_STOP;
        }
        if (k == K.KEY_Return || k == K.KEY_KP_Enter) {
            if (this.sel) this.launch(this.sel); else if (s && !this.list.length && this.placeHits.length) this.placeHits[0]._run();
            return Clutter.EVENT_STOP;
        }
        if (k == K.KEY_Tab || k == K.KEY_ISO_Left_Tab) { this.go(this.shown ? 0 : 1); return Clutter.EVENT_STOP; }
        const up = k == K.KEY_Up, down = k == K.KEY_Down;
        if (up || down || this.dimmed && (k == K.KEY_Left || k == K.KEY_Right)) { this.finish(); if (this.rest) this.rest(1e4); }      // the arrows need all the results
        if (this.dimmed) return this.step(k, st);
        if (!s && (up || down || k == K.KEY_Left || k == K.KEY_Right)) { this.near(k); return Clutter.EVENT_STOP; }
        return Clutter.EVENT_PROPAGATE;
    }
    // The arrow keys in the results: up and down by a line, left and right by one. Left and right stay with the
    // text while its cursor isn't at the end, and left does so at the first result.
    step(k, st) {
        const K = Clutter, L = this.list, n = L.length, i = L.indexOf(this.sel), N = this.pages[this.shown]._at.N;
        const up = k == K.KEY_Up, down = k == K.KEY_Down, left = k == K.KEY_Left, right = k == K.KEY_Right, text = this.entry.clutter_text, at = text.get_cursor_position();
        if (!up && !down && !left && !right) return K.EVENT_PROPAGATE;
        if ((left || right) && (st & (K.ModifierType.CONTROL_MASK | K.ModifierType.SHIFT_MASK) || text.get_selection() || at >= 0 && at < [...text.text].length || left && i <= 0)) return K.EVENT_PROPAGATE;
        if (!n) return K.EVENT_STOP;
        let j = 0;
        if (i < 0) j = 0;
        else if (right) j = Math.min(i + 1, n - 1);
        else if (left) j = i - 1;
        else if (up) j = i >= N ? i - N : (i + n - 1) % n;
        else if (i + N < n) j = i + N;
        else j = Math.floor(i / N) < Math.floor((n - 1) / N) ? n - 1 : (i + 1) % n;
        this.spot = 'tile';
        this.pick(L[j]);
        const t = L[j].tile;
        if (!t._l || t._l.clutter_text.get_layout().is_ellipsized()) this.showTip(t, L[j].name);
        return K.EVENT_STOP;
    }
    launch(a) { this.a.close(); a.app.open_new_window(-1); }

    // ---- mouse
    _under(src) {
        for (let a = src; a && a !== this.root; a = a.get_parent()) if (a._run || a._app || a._grip || a._slide) return a;
        return null;
    }
    hover(a) {
        const old = this._hot;
        if (old === a) return;
        this._hot = a;
        this.stop('aim');
        if (old && old._hov) { old._hov = false; this.mark(old); this.tip.hide(); }
        if (old) { if (old._base != null && !(old._place && this.placeHits.includes(old))) old.style = old._base; if (old._enter) old._enter(false); if (old._tip) this.tip.hide(); old.connected_id && old.disconnect(old.connected_id); old.connected_id = 0; }
        this.cursor(a ? a._grip : null);
        if (a && a._app) { this.quiet = false; this.spot = a === a._app.tile ? 'tile' : 'row'; }
        else if (this.calm && a && a._run && !(this.menu && this.menu.contains(a))) {
            // on a button: let go of the app the mouse came from, so Enter is back at the first one
            this.quiet = true;
            this.sel = this.home();
        }
        const lit = a && a._app ? a._app : this.quiet ? null : this.sel;
        if (lit !== this.lit || a && a._app) this.light(lit);
        if (!a) return;
        a.connected_id = a.connect('destroy', () => { if (this._hot === a) this._hot = null; });
        if (a._over) a.style = a._over;
        if (a._enter) a._enter(true);
        if (a._tip) this.showTip(a, a._tip);
        if (!a._app) return;
        if (a === a._app.tile) {
            a._hov = true;
            this.mark(a);
            if (!a._l || a._l.clutter_text.get_layout().is_ellipsized()) this.showTip(a, a._app.name);
        }
        this.settle();
    }
    // Lights what lies under the mouse after something changed there while the mouse stood still. Apps only
    // if the mouse was used last: opening the menu or typing must not hand Enter to the app that happens to be there.
    look() {
        if (!this.a.isOpen || this.a.deck !== this || !this.timers || this.timers.look) return;
        let tries = 0;
        this.timers.look = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 30, () => {
            const [x, y] = global.get_pointer(), r = this.root, src = global.stage.get_actor_at_pos(Clutter.PickMode.REACTIVE, x, y);
            // just redrawn and not on the screen yet: look again in a moment
            if (x >= r.x && y >= r.y && x < r.x + r.width && y < r.y + r.height && !(src && r.contains(src)) && tries++ < 20) return GLib.SOURCE_CONTINUE;
            delete this.timers.look;
            if (this.drag) return GLib.SOURCE_REMOVE;
            const a = this._under(src);
            if (this.byMouse === false || a && a._app && !this.byMouse) { if (this._hot && !this._hot.mapped) this.hover(null); }
            else if (a !== this._hot) this.hover(a);
            return GLib.SOURCE_REMOVE;
        });
    }
    stop(name) { if (this.timers[name]) { GLib.source_remove(this.timers[name]); delete this.timers[name]; } }
    // The left pane shows the app under the mouse, but not one that is only being crossed on the way to
    // the pane's buttons: while the mouse heads there, the pane waits until it rests on something.
    settle() {
        const a = this._hot;
        this.stop('aim');
        if (!a || !a._app || a._app === this.sel) return;
        if (this.calm) { this.pick(a._app, 'mouse'); return; }      // no pane to reach, so nothing to wait for
        this._waits = this._aim;
        this.timers.aim = GLib.timeout_add(GLib.PRIORITY_DEFAULT, this._aim ? 140 : 30, () => {
            delete this.timers.aim;
            if (this._hot === a && a._app) this.pick(a._app, 'mouse');
            return GLib.SOURCE_REMOVE;
        });
    }
    // Is the mouse on its way to the buttons in the left pane?
    track(x, y) {
        const p = this._from;
        if (!p) { this._from = [x, y]; return; }
        const dx = x - p[0], dy = y - p[1];
        if (Math.abs(dx) + Math.abs(dy) < 6) return;
        this._from = [x, y];
        const [px, py] = this.left.get_transformed_position(), edge = px + this.left.width;
        if (x > edge) { const at = y + dy / dx * (edge - x); this._aim = dx < 0 && at > py - 60 && at < py + this.left.height + 60; }
        else this._aim = y > this.acts.get_transformed_position()[1] ? dy < 0 : true;      // inside the pane: going up from the list
    }
    event(actor, e) {
        const type = e.type(), press = type == Clutter.EventType.BUTTON_PRESS || type == Clutter.EventType.BUTTON_RELEASE;
        // After a quick move the event can still name the item the pointer came from, so clicks look at the position.
        const src = press ? global.stage.get_actor_at_pos(Clutter.PickMode.REACTIVE, ...e.get_coords()) || e.get_source() : e.get_source();
        if (press) this.byMouse = true;
        if (type == Clutter.EventType.SCROLL) { this.byMouse = true; this.wheel = GLib.get_monotonic_time(); }
        if (type == Clutter.EventType.MOTION || type == Clutter.EventType.ENTER) {
            const at = e.get_coords().join();
            if (at == this._at) return Clutter.EVENT_PROPAGATE;       // the menu moved, not the mouse
            this._at = at;
            this.byMouse = true;
            const t = this._pressed;
            if (t && t._app && t === t._app.tile && e.get_state() & Clutter.ModifierType.BUTTON1_MASK) {
                const [x, y] = e.get_coords(), [px, py] = this._down;
                if (Math.max(Math.abs(x - px), Math.abs(y - py)) > Gtk.Settings.get_default().gtk_dnd_drag_threshold * global.ui_scale) { this.carry(t, [x, y]); return Clutter.EVENT_STOP; }
            }
            if (!this.calm) this.track(...e.get_coords());
            const now = this._under(src);
            if (now === this._hot) { if (this.timers.aim && (this._aim || this._waits)) this.settle(); } else this.hover(now);
            return Clutter.EVENT_PROPAGATE;
        }
        if (type == Clutter.EventType.BUTTON_PRESS) {
            if (!this.root.contains(src)) { this.a.close(); return Clutter.EVENT_STOP; }
            if (this.pages.some(p => p.get_vscroll_bar().contains(src))) return Clutter.EVENT_PROPAGATE;
            this._pressed = this._under(src);
            this._down = e.get_coords();
            if (this.menu && !this.menu.contains(src)) { this.closeMenu(); this._pressed = null; }
            if (this.panel && !this.panel.contains(src) && this._pressed !== this.gear) { this.closePanel(); this._pressed = null; }
            if (this._pressed && this._pressed._grip && e.get_button() == 1) {
                const g = this._pressed._grip;
                this._pressed = null;
                if (e.get_click_count() == 2) this.a.resize(0, 0); else this.dragStart(g, e.get_coords());
                return Clutter.EVENT_STOP;
            }
            if (this._pressed && this._pressed._slide && e.get_button() == 1) {
                const b = this._pressed;
                this._pressed = null;
                this.slide(b, e.get_coords());
                return Clutter.EVENT_STOP;
            }
            return !this.entry.contains(src);
        }
        if (type == Clutter.EventType.BUTTON_RELEASE) {
            const a = this._under(src), was = this._pressed;
            this._pressed = null;
            if (!a || a !== was) return Clutter.EVENT_PROPAGATE;
            if (e.get_button() == 3 && a._app) this.openMenu(a._app, e.get_coords());
            else if (e.get_button() == 1 && a._run) a._run();
            return Clutter.EVENT_STOP;
        }
        if (type == Clutter.EventType.SCROLL && e.get_state() & Clutter.ModifierType.CONTROL_MASK) {
            const d = e.get_scroll_direction();
            if (d == Clutter.ScrollDirection.UP) this.a.size(1); else if (d == Clutter.ScrollDirection.DOWN) this.a.size(-1);
            return Clutter.EVENT_STOP;
        }
        // the wheel over a slider: one step at a time
        const on = type == Clutter.EventType.SCROLL && this.panel && this._under(src);
        if (on && on._slide) {
            const {prop} = on._slide, [lo, hi, step] = RANGE[prop], w = e.get_scroll_direction(), by = w == Clutter.ScrollDirection.UP ? step : w == Clutter.ScrollDirection.DOWN ? -step : 0;
            const v = clamp(this.a.now(prop) + by, lo, hi);
            this.knobs[prop](v);
            this.a.change(prop, v);
            return Clutter.EVENT_STOP;
        }
        return Clutter.EVENT_PROPAGATE;
    }

    // ---- right-click menu for one app
    openMenu(a, [ex, ey]) {
        this.closeMenu();
        this.pick(a);
        const favs = AppFavorites.getAppFavorites(), pinned = favs.isFavorite(a.id), info = a.app.get_app_info(), file = info && info.get_filename();
        const items = (info ? info.list_actions() : []).slice(0, 6).map(id => [info.get_action_name(id), 'xsi-list-add', () => { this.a.close(); info.launch_action(id, global.create_app_launch_context()); }]);
        const own = items.length;
        items.push([pinned ? _('Unpin') : _('Pin'), pinned ? 'xsi-starred' : 'xsi-non-starred', () => { this.closeMenu(); if (pinned) favs.removeFavorite(a.id); else favs.addFavorite(a.id); this.search(); }]);
        const go = f => () => { this.a.close(); f(); };
        if (Main.gpu_offload_supported) items.push([_('Run with dedicated GPU'), 'xsi-cpu', go(() => a.app.launch_offloaded(0, [], -1))]);
        const bar = Main.AppletManager.get_role_provider(Main.AppletManager.Roles.PANEL_LAUNCHER);
        if (bar) items.push([_('Add to panel'), 'xsi-list-add', go(() => bar.acceptNewLauncher(a.id))]);
        if (file) {
            items.push([_('Add to desktop'), 'xsi-computer', go(() => this.a.toDesktop(file))]);
            items.push([_('Properties'), 'xsi-document-properties', go(() => Util.spawn(['cinnamon-desktop-editor', '-mlauncher', '-o' + file]))]);
            if (GLib.find_program_in_path('cinnamon-remove-application')) items.push([_('Uninstall'), 'xsi-edit-delete', go(() => Util.spawn(['cinnamon-remove-application', file]))]);
        }
        this.popup(items, [ex, ey], own);
    }
    // A small menu. What doesn't fit below each other goes into more columns.
    popup(items, [ex, ey], own, above) {
        this.closeMenu();
        const c = this.c, fs = this.fs, rh = 34 * fs, st = `border-radius: ${this.F(this.q)};`;
        const rows = Math.max(1, Math.min(items.length, Math.floor((this.H - 28) / rh))), cols = Math.ceil(items.length / rows), cw = Math.min(250 * fs, (this.W - 16) / cols), w = cw * cols, h = rows * rh + 12;
        const [rx, ry] = this.root.get_transformed_position(), k = this.Z * global.ui_scale;
        const m = this.menu = this.box(this.root, clamp((ex - rx) / k, 8, this.W - w - 8), clamp((ey - ry) / k - (above ? h : 0), 8, this.H - h - 8), w, h, `background-color: ${c.raised}; border: 1px solid ${c.line}; border-radius: ${this.F(Math.min(12, this.R))};`, {reactive: true});
        if (own) this.box(m, 14, 6 + own * rh, w - 28, 1, `background-color: ${c.line};`);
        items.forEach(([n, icon, run], i) => {
            const b = this.hot(this.box(m, 6 + Math.floor(i / rows) * cw, 6 + i % rows * rh, cw - 12, rh, null, {accessible_name: n}), run, st, st + `background-color: ${c.hover};`);
            this.symbol(b, icon, 16, 40, rh, c.soft);
            this.text(b, 40, rh / 2 - 10.5 * fs, cw - 60, 0, n, '');
        });
    }
    closeMenu() { if (!this.menu) return; this.menu.destroy(); this.menu = null; this.look(); }

    // ---- settings: pictures of the looks and themes on top, and below them cards with what belongs together
    openPanel(soft) {
        this.closePanel();
        this.look();
        this.tip.hide();
        const a = this.a, c = this.c, M = 14, G = 12, cw = 410, rh = 36, hd = 32, end = 8;
        const top = hd + 66 + 26 + 10, looks = hd + 6 * rh + end, win = hd + 2 * rh + end, apps = hd + (4 - (this.flat ? 1 : 0) - (this.asList ? 1 : 0)) * rh + end, size = looks + win - apps, W = 2 * (cw + M) + G, H = 2 * (M + G) + top + looks + win;
        // smaller where the window is too small for it, and over the search field if it has to be
        const held = a.sliding, f = held ? held.f : Math.min(this.fs, (this.H - 2 * this.pad) / H, (this.W - 2 * this.pad) / W), k = f / this.fs;
        this.panelF = f;
        this.knobs = {};
        const x = held ? held.x : Math.max(this.pad, this.W - this.pad - 12 - W * f), y = held ? held.y : Math.max(this.pad, Math.min(this.pad + this.topH + 8, this.H - this.pad - H * f));
        const p = this.panel = this.box(this.root, x, y, W * f, H * f, `background-color: ${c.solid}; border: 1px solid ${c.line}; border-radius: ${this.F(this.R)}; box-shadow: 0 ${this.F(6)} ${this.F(28)} rgba(0,0,0,${this.lightIcons ? .3 : .55}); ${this.T(k)}`, {reactive: true});
        const pick = (label, prop, ...opts) => [label, opts.map(([v, n]) => [n, () => a.change(prop, v), a[prop] == v])];
        const flip = (label, prop) => [label, {on: !!a[prop], run: () => a.change(prop, !a[prop])}];
        const range = (label, prop, unit) => [label, {prop, unit}];
        const step = d => a.resize(Math.round(this.W + d * 90), Math.round(this.H + d * 60));
        const L = M, R = M + cw + G, y1 = M + top + G;
        const card = (left, y, h, title, rows, each) => {
            this.box(p, left * f, y * f, cw * f, h * f, `background-color: ${c.card}; border-radius: ${this.F(this.q + 2)};`);
            this.text(p, (left + 16) * f, (y + 9) * f, (cw - 32) * f, 0, title, `color: ${c.mut}; ${this.T(.87 * k)}`);
            (rows || []).forEach((r, i) => this.setting(p, left * f, (y + hd + i * (each || rh)) * f, cw * f, (each || rh) * f, f, r));
        };
        card(L, M, top, _('Style'));
        this.previews(p, L, M + hd, cw, f, _('Style'), 'look', [['calm', _('Calm')], ['full', _('Detailed')]]);
        card(R, M, top, _('Theme'));
        this.previews(p, R, M + hd, cw, f, _('Theme'), 'theme', [['dark', _('Dark')], ['light', _('Light')], ['paper', _('Paper')]]);
        card(L, y1, looks, _('Look'), [
            [_('Accent')],
            pick(_('Background tint'), 'tint', ['off', _('Off')], ['soft', _('Soft')], ['strong', _('Strong')]),
            pick(_('Icons'), 'iconStyle', ['tiles', _('Matching tiles')], ['desktop', _('Desktop')]),
            pick(_('Corners'), 'corners', ['round', _('Round')], ['square', _('Square')]),
            pick(_('Open and close'), 'animation', ['off', _('Off')], ['fade', _('Fade')], ['slide', _('Slide')], ['zoom', _('Zoom')]),
            pick(_('Live background'), 'live', ['off', _('Off')], ['orbit', 'Orbit'], ['drift', 'Drift'], ['glow', 'Glow'])
        ]);
        card(L, y1 + looks + G, win, _('Window'), [
            pick(_('View'), 'view', ['window', _('Window')], ['full', _('Full screen')]),
            this.full ? flip(_('Taskbar'), 'bar') : [_('Window size'), [['−', () => step(-1)], [`${Math.round(this.W)} × ${Math.round(this.H)}`, null], ['+', () => step(1)], [_('Auto'), () => a.resize(0, 0), !a.winW && !a.winH]]]
        ]);
        card(R, y1, apps, _('Apps'), [
            pick(_('Show as'), 'shape', ['grid', _('Grid')], ['columns', _('Columns')], ['list', _('List')]),
            pick(_('Order'), 'order', ['groups', _('Categories')], ['az', _('A to Z')]),
            // only what has an effect now
            ...this.flat ? [] : [pick(_('Category names'), 'heads', ['auto', _('Auto')], ['side', _('Beside')], ['top', _('Above')])],
            ...this.asList ? [] : [flip(_('App names'), this.full ? 'namesFull' : 'namesWindow')]
        ]);
        card(R, y1 + apps + G, size, _('Size'), [range(_('Icon size'), 'iconSize', ''), range(_('Spacing'), 'spacing', '%'), range(_('Text size'), 'textSize', '%')], (size - hd - end) / 3);
        if (!soft || !Main.animations_enabled) return;
        p.opacity = 0;
        p.ease({opacity: 255, duration: 120, mode: Clutter.AnimationMode.EASE_OUT_QUAD});
    }
    // One line: a name on the left and on the right the choices, a switch, a slider or the accent colours.
    setting(p, left, y, w, rh, f, [n, what]) {
        const c = this.c, right = left + w - 16 * f;
        this.text(p, left + 16 * f, y + rh / 2 - 10.5 * f, w * .4, 0, n, `color: ${c.tx};`);
        if (!what) this.accents(p, right, y, rh, f);
        else if (what.prop) this.slider(p, right, y, rh, f, n, what);
        else if (Array.isArray(what)) this.choices(p, right, y, rh, f, n, what);
        else {
            const {on, run} = what, h = 22 * f, b = this.box(p, right - 42 * f, y + (rh - h) / 2, 42 * f, h, `background-color: ${on ? c.f : c.seg}; border: 1px solid ${on ? c.b : c.line}; border-radius: ${this.F(this.a.corners == 'square' ? 2 : h / 2)};`, {accessible_name: `${n}: ${on ? _('On') : _('Off')}`});
            const s = h - 8 * f, knob = this.box(b, on ? 42 * f - s - 5 * f : 3 * f, 3 * f, s, s, `background-color: ${on ? c.on : c.mut}; border-radius: ${this.F(this.a.corners == 'square' ? 1 : s / 2)};`);
            knob.set_pivot_point(.5, .5);
            this.hot(b, run);
            b._enter = hot => knob.ease({scale_x: hot ? 1.15 : 1, scale_y: hot ? 1.15 : 1, duration: 150, mode: Clutter.AnimationMode.EASE_OUT_QUAD});
        }
    }
    choices(p, right, y, rh, f, n, opts) {
        const c = this.c, sh = 30 * f, seg = this.box(p, 0, y + (rh - sh) / 2, 10, sh, `background-color: ${c.seg}; border-radius: ${this.F(this.q)};`);
        let x = this.P(3);
        for (const [t, run, on] of opts) {
            const b = this.box(seg, 0, 3, 10, sh - 6, `border-radius: ${this.F(Math.max(1, this.q - 2))}; ${on ? `background-color: ${c.f};` : ''}`, {accessible_name: `${n}: ${t}`}), l = new St.Label({text: t, style: `color: ${on ? c.on : run ? c.mut : c.hi};`});
            b.add_actor(l);
            b.width = wide(l) + this.P(22 * f);
            b.x = x; x += b.width;
            l.set_position(this.P(11 * f), Math.round((b.height - l.get_preferred_height(-1)[1]) / 2));
            if (!run) continue;
            this.hot(b, run, b.style, on ? b.style : b.style + `background-color: ${c.hover};`);
            b._enter = hot => { l.style = `color: ${on ? c.on : hot ? c.hi : c.mut};`; };
        }
        seg.width = x + this.P(3);
        seg.x = this.P(right) - seg.width;
    }
    // Small drawings of the menu, as it would look with that choice
    previews(p, left, y, w, f, n, prop, opts) {
        const c = this.c, a = this.a, gap = 10, tw = (w - 32 - gap * (opts.length - 1)) / opts.length, h = 66;
        opts.forEach(([v, t], i) => {
            const on = a[prop] == v, x = (left + 16 + i * (tw + gap)) * f, st = col => `border: 2px solid ${col}; border-radius: ${this.F(this.q)};`;
            const b = this.hot(this.box(p, x, y * f, tw * f, (h + 26) * f, null, {accessible_name: `${n}: ${t}`}), () => a.change(prop, v));
            const frame = this.box(b, 0, 0, tw * f, h * f, st(on ? c.b : c.line)), at = Math.round(2 * global.ui_scale) + this.P(1);
            const pic = this.mini(frame.width - 2 * at, frame.height - 2 * at, prop == 'look' ? v : a.look, prop == 'theme' ? v : a.theme);
            pic.set_position(at, at);
            frame.add_actor(pic);
            const l = this.text(b, 0, (h + 4) * f, tw * f, 0, t, `color: ${on ? c.hi : c.mut};`, 'c');
            b._enter = hot => { if (on) return; frame.style = st(hot ? c.mut : c.line); l.style = `text-align: center; color: ${hot ? c.hi : c.mut};`; };
        });
    }
    mini(w, h, look, theme) {
        const c = THEMES[theme] || THEMES.dark, accent = (ACCENTS[this.a.accent] || ACCENTS.arc)[theme == 'dark' ? 0 : 2], round = this.a.corners == 'square' ? .3 : 1;
        return draw(w, h, cr => {
            const u = h / 60, W = w / u, lw = W * .27, calm = look != 'full';
            cr.scale(u, u);
            const box = (x, y, bw, bh, r, col, al) => {
                r = Math.min(r * round, bw / 2, bh / 2);
                cr.newSubPath();
                [[x + bw - r, y + r, -.5], [x + bw - r, y + bh - r, 0], [x + r, y + bh - r, .5], [x + r, y + r, 1]].forEach(([cx, cy, q]) => cr.arc(cx, cy, r, q * Math.PI, (q + .5) * Math.PI));
                cr.closePath(); cr.setSourceRGBA(...rgb(col), al || 1); cr.fill();
            };
            const icons = (x, y, bw, lines) => { const n = Math.floor(bw / 10), s = bw / n; for (let j = 0; j < lines; j++) for (let i = 0; i < n - (j % 2 ? 2 : 0); i++) box(x + i * s + (s - 5) / 2, y + j * 9, 5, 5, 1.5, i || j ? c.mut : accent, i || j ? .75 : 1); };
            box(0, 0, W, 60, 6, c.solid);
            const rx = 5 + lw + 4, rw = W - rx - 5;
            if (calm) {
                box(5, 5, 7, 7, 3.5, c.mut); box(14, 7, lw * .5, 3, 1.5, c.soft);
                box(rx, 5, rw, 8, 2.5, c.card);
                for (let i = 0; i < 4; i++) { box(5, 19 + i * 8, 4.5, 4.5, 1.2, i ? c.mut : accent); box(12, 20 + i * 8, lw * (i % 2 ? .42 : .6), 2.5, 1.2, c.soft, .8); }
                icons(rx, 19, rw, 4);
            } else {
                box(5, 5, lw, 9, 3, c.card); box(rx, 5, rw, 9, 3, c.card);
                box(5, 17, lw, 38, 3, c.card);
                cr.newSubPath(); cr.setLineWidth(1.6); cr.setSourceRGB(...rgb(accent)); cr.arc(5 + lw / 2, 27, 6, -.5 * Math.PI, 1.1 * Math.PI); cr.stroke();
                for (let i = 0; i < 3; i++) box(5 + lw * .18, 38 + i * 5, lw * .64, 2.2, 1.1, c.mut, .8);
                box(rx, 17, rw, 17.5, 3, c.card); box(rx, 37, rw, 18, 3, c.card);
                icons(rx + 2, 19, rw - 4, 2); icons(rx + 2, 39, rw - 4, 2);
            }
        });
    }
    slider(p, right, y, rh, f, n, {prop, unit}) {
        const c = this.c, a = this.a, [lo, hi, , usual] = RANGE[prop], w = 196 * f, s = 16 * f, h = rh, tw = 46 * f, px = v => this.P(s / 2) + (b.width - 2 * this.P(s / 2)) * (v - lo) / (hi - lo);
        const num = this.text(p, right - tw, y + rh / 2 - 10.5 * f, tw, 0, '', `color: ${c.hi};`, 'r');
        const b = this.box(p, right - tw - 6 * f - w, y + (rh - h) / 2, w, h, null, {reactive: true}), r = k => `border-radius: ${this.F(this.a.corners == 'square' ? 1 : k)};`, mid = h / 2;
        this.box(b, s / 2, mid - 2 * f, w - s, 4 * f, `background-color: ${c.line}; ${r(2 * f)}`);
        const fill = this.box(b, s / 2, mid - 2 * f, 1, 4 * f, `background-color: ${c.b}; ${r(2 * f)}`);
        const tick = this.box(b, 0, mid + 7 * f, 2, 4 * f, `background-color: ${c.mut};`);       // where a new menu has it
        tick.x = Math.round(px(usual) - tick.width / 2);
        const knob = this.box(b, 0, mid - s / 2, s, s, `background-color: ${c.b}; border: 2px solid ${c.card}; ${r(s / 2)}`);
        knob.set_pivot_point(.5, .5);
        b._enter = hot => knob.ease({scale_x: hot ? 1.2 : 1, scale_y: hot ? 1.2 : 1, duration: 150, mode: Clutter.AnimationMode.EASE_OUT_QUAD});
        const set = v => { knob.x = Math.round(px(v) - knob.width / 2); fill.width = Math.max(1, Math.round(px(v)) - fill.x); num.text = v + unit; b.accessible_name = `${n}: ${v}${unit}`; };
        b._slide = {prop, px};
        this.knobs[prop] = set;
        set(a.now(prop));
        if (a.sliding && a.sliding.prop == prop) knob.set_scale(1.2, 1.2);
    }
    // Moving a slider changes the menu at once, where the computer is fast enough for that, and otherwise when the mouse lets
    // go. Each time the menu is built anew, so what has to outlast that is kept by the applet: the value, and the size of the
    // window and the panel, which stay as they are until the end. So the slider never runs away from under the mouse.
    slide(b, at) {
        const a = this.a, {prop, px} = b._slide, [lo, hi, step] = RANGE[prop], from = a.now(prop), x0 = b.get_transformed_position()[0] + px(lo), len = px(hi) - px(lo);
        const off = at[0] - x0 - (px(from) - px(lo)), grab = Math.abs(off) <= this.P(10 * this.panelF) ? off : 0;      // taken beside its middle it doesn't jump
        const s = a.sliding = {prop, v: from, W: this.W, H: this.H, f: this.panelF, x: this.U(this.panel.x), y: this.U(this.panel.y)};
        let built = from, soon = 0;
        const d = {
            to: ([x]) => {
                const v = grab && x == at[0] ? from : clamp(Math.round((lo + (x - grab - x0) / len * (hi - lo)) / step) * step, lo, hi);
                if (v === s.v) return;
                s.v = v;
                a.deck.knobs[prop](v);
                if (soon || a.took > 90) return;
                soon = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 40, () => {
                    soon = 0;
                    if (s.v !== built) { built = s.v; a.refresh(); }
                    return GLib.SOURCE_REMOVE;
                });
            },
            end: keep => {
                global.stage.disconnect(d.id);
                if (soon) GLib.source_remove(soon);
                a.sliding = a.deck.drag = null;
                if (keep && s.v !== from) { a.change(prop, s.v); return; }
                a.deck.knobs[prop](from);
                if (built !== from) a.refresh();
                a.deck.look();
            }
        };
        this.tip.hide();
        this.follow(d, at);
    }
    accents(p, right, y, rh, f) {
        const c = this.c, a = this.a, s = 24 * f, keys = Object.keys(ACCENTS);
        keys.forEach((k, i) => {
            const on = a.accent == k, b = this.hot(this.box(p, right - (keys.length - i) * (s + 10 * f) + 10 * f, y + (rh - s) / 2, s, s, `background-color: ${ACCENTS[k][this.lightIcons ? 2 : 0]}; border-radius: ${this.F(s / 2)}; border: ${on ? 3 : 0}px solid ${c.hi};`, {accessible_name: k}), () => a.change('accent', k));
            b.set_pivot_point(.5, .5);
            b._enter = hot => b.ease({scale_x: hot ? 1.2 : 1, scale_y: hot ? 1.2 : 1, duration: 180, mode: Clutter.AnimationMode.EASE_OUT_BACK});
            b._tip = k[0].toUpperCase() + k.slice(1);
        });
    }
    closePanel() { if (!this.panel) return; this.panel.destroy(); this.panel = null; this.look(); }
}

class ArcDeckApplet extends Applet.TextIconApplet {
    constructor(metadata, orientation, panelHeight, instanceId) {
        super(orientation, panelHeight, instanceId);
        this.setAllowedLayout(Applet.AllowedLayout.BOTH);
        this.set_applet_tooltip(_("Menu"));
        this.path = metadata.path;
        this.orientation = orientation;
        this.deck = null;
        this.groups = null;
        this.shade = null;
        this.redo = this.soon = this.claim = this.took = 0;
        this.sliding = null;
        this.files = new Map();         // path: is it missing?
        this.faces = new Set();         // the pictures that come with the menu
        this.user = AccountsService.UserManager.get_default().get_user(GLib.get_user_name());

        const s = this.settings = new Settings.AppletSettings(this, metadata.uuid, instanceId), look = () => this.refresh();
        const own = [['view', 'view'], ['full-panel', 'bar'], ['apps-as', 'shape'], ['names-window', 'namesWindow'], ['names-full', 'namesFull'], ['text-size', 'textSize'], ['theme', 'theme'], ['accent', 'accent'], ['corners', 'corners'], ['live', 'live'], ['all-folders', 'allFolders'], ['icon-pixels', 'iconSize'], ['space', 'spacing'], ['app-order', 'order'], ['category-names', 'heads'], ['window-width', 'winW'], ['window-height', 'winH'], ['tint', 'tint'], ['icon-style', 'iconStyle'], ['animation', 'animation']];
        this.carryOver();
        for (const [k, p] of own) s.bind(k, p, p == 'animation' ? null : look);
        this.own = own.map(o => o[0]);
        s.bind('look', 'look', () => { this.swapLook(); look(); });
        this.swapLook();
        s.bind('menu-icon', 'menuIcon', () => this.button());
        s.bind('menu-icon-size', 'menuIconSize', () => this.button());
        s.bind('menu-label', 'menuLabel', () => this.button());
        s.bind('overlay-key', 'overlayKey', () => this.hotkey());
        this.button();
        this.hotkey();

        const edit = new PopupMenu.PopupIconMenuItem(_("Edit menu"), sym("xsi-document-edit"), St.IconType.SYMBOLIC);
        edit.connect('activate', () => Util.spawn(['cinnamon-menu-editor']));
        this._applet_context_menu.addMenuItem(edit);

        const stale = () => { this.groups = null; this.files.clear(); this.drop(); };
        this.ifc = new Gio.Settings({schema_id: 'org.cinnamon.desktop.interface'});
        this.sig = new SignalManager.SignalManager(null);
        this.sig.connect(appsys, 'installed-changed', stale);
        this.sig.connect(AppFavorites.getAppFavorites(), 'changed', () => { if (this.deck && this.isOpen) this.deck.search(); });
        this.sig.connect(Main.placesManager, 'places-updated', () => this.drop());
        this.sig.connect(Main.layoutManager, 'monitors-changed', () => { this.close(); this.drop(); });
        this.sig.connect(global, 'scale-changed', () => { this.close(); this.drop(); });
        this.sig.connect(this.ifc, 'changed::icon-theme', () => this.drop());
        this.sig.connect(global.settings, 'changed::enabled-applets', () => this.hotkey());
        this.sig.connect(this.user, 'notify::is-loaded', () => this.loadPhoto());
        this.sig.connect(this.user, 'changed', () => this.loadPhoto());
        this.loadPhoto();
        FileUtils.listDirAsync(Gio.File.new_for_path(this.path + '/icons/dark'), all => {
            this.faces = new Set(all.map(f => f.get_name()));
            if (this.deck) this.drop();
        });
        this.prepare(2500);
    }

    // Is this file gone? It is looked up in the background; until the answer is there it counts as present.
    missing(path) {
        if (!this.files.has(path)) {
            this.files.set(path, false);
            Gio.File.new_for_path(path).query_info_async('standard::type', Gio.FileQueryInfoFlags.NONE, GLib.PRIORITY_LOW, null, (file, res) => {
                try { file.query_info_finish(res); } catch (e) {
                    if (this.gone) return;
                    this.files.set(path, true);
                    this.drop();
                }
            });
        }
        return this.files.get(path);
    }

    // The account photo, read in the background whenever it changes. Without one the menu shows a symbol.
    loadPhoto() {
        const path = this.user.get_icon_file(), turn = this.photoTurn = (this.photoTurn || 0) + 1;
        if (path !== this.photoPath) {
            this.photoPath = path;
            this.unwatchPhoto();
            // the system only allows so many watched files; without this one the photo is still shown
            if (path) try {
                this.photoWatch = Gio.File.new_for_path(path).monitor_file(Gio.FileMonitorFlags.NONE, null);
                this.sig.connect(this.photoWatch, 'changed', () => this.loadPhoto());
            } catch (e) { global.logWarning('Arc Deck: ' + e.message); }
        }
        const show = pix => {
            if (this.gone || turn != this.photoTurn || !pix && !this.photo) return;
            this.photo = pix;
            if (this.deck) this.drop();
        };
        if (!path) { show(null); return; }
        Gio.File.new_for_path(path).read_async(GLib.PRIORITY_LOW, null, (file, res) => {
            try {
                GdkPixbuf.Pixbuf.new_from_stream_at_scale_async(file.read_finish(res), -1, 320 * global.ui_scale, true, null, (o, done) => {
                    try { show(GdkPixbuf.Pixbuf.new_from_stream_finish(done)); } catch (e) { show(null); }
                });
            } catch (e) { show(null); }
        });
    }
    unwatchPhoto() {
        if (!this.photoWatch) return;
        this.sig.disconnect('changed', this.photoWatch);
        this.photoWatch.cancel();
        this.photoWatch = null;
    }

    // Cinnamon's own clock. With this format it speaks up once a minute, also where the panel shows seconds.
    get wallClock() {
        if (!this._wall) { this._wall = new CinnamonDesktop.WallClock(); this._wall.set_format_string('%H:%M'); }
        return this._wall;
    }
    get clock24() { return this.ifc.get_boolean('clock-use-24h'); }

    button() {
        const i = this.menuIcon || 'arc-deck';          // in the icons folder, where Cinnamon finds it by name
        try {
            if (GLib.path_is_absolute(i)) { if (/symbolic/.test(i)) this.set_applet_icon_symbolic_path(i); else this.set_applet_icon_path(i); }
            else if (/symbolic/.test(i)) this.set_applet_icon_symbolic_name(i); else this.set_applet_icon_name(i);
            if (this._applet_icon) this._applet_icon.set_icon_size(Math.min(this.menuIconSize, this.panel ? this.panel.height : 96));
        } catch (e) { global.logWarning('Arc Deck: ' + e.message); }
        this.set_applet_label(this.menuLabel || '');
    }
    // While Mint's own menu is in a panel it keeps its keys. This menu waits until that one has started, to see which they are,
    // and when it is removed, until it has let go of them.
    hotkey() {
        if (this.claim) GLib.source_remove(this.claim);
        this.claim = 0;
        const mint = 'menu@cinnamon.org';
        const both = global.settings.get_strv('enabled-applets').some(a => a.includes(`:${mint}:`)), wait = both || this.shared;
        this.shared = both;
        if (!wait) { this.claimKeys([]); return; }
        this.claim = GLib.timeout_add(GLib.PRIORITY_LOW, 1500, () => {
            this.claim = 0;
            this.claimKeys(AppletManager.getRunningInstancesForUuid(mint).flatMap(m => (m.overlayKey || '').split('::')));
            return GLib.SOURCE_REMOVE;
        });
    }
    claimKeys(taken) {
        const keys = (this.overlayKey || '').split('::').filter(k => k && !taken.includes(k)).join('::');
        const press = () => { if (!Main.overview.visible && !Main.expo.visible) this.toggle(); };
        this.releaseKeys();
        if (!keys) return;
        if (Main.keybindingManager.addXletHotKey) Main.keybindingManager.addXletHotKey(this, 'overlay-key', keys, press);
        else Main.keybindingManager.addHotKey('overlay-key-' + this.instance_id, keys, press);         // before Cinnamon 6.6
    }
    releaseKeys() {
        if (Main.keybindingManager.removeXletHotKey) Main.keybindingManager.removeXletHotKey(this, 'overlay-key');
        else Main.keybindingManager.removeHotKey('overlay-key-' + this.instance_id);
    }

    // ---- opening and closing
    get isOpen() { return !!this.active; }
    toggle() { if (this.isOpen) this.close(); else this.open(); }
    get monitor() { return Main.layoutManager.findMonitorForActor(this.actor) || Main.layoutManager.primaryMonitor; }
    // The screen without its taskbars, unless full screen covers them. One that hides by itself takes no room.
    area(m) {
        let {x, y, width, height} = m;
        if (this.bar) for (const p of Main.panelManager.getPanelsInMonitor(m.index)) {
            if (!p || p._autohideSettings != 'false') continue;
            const s = p.panelPosition;      // top, bottom, left, right
            if (s < 2) height -= p.height; else width -= p.height;
            if (s == 0) y += p.height;
            if (s == 2) x += p.height;
        }
        return {x, y, width, height};
    }
    // Changes when the screen or a taskbar does, so a menu built earlier is not shown at the wrong size.
    fits(m) { return JSON.stringify([m.x, m.y, m.width, m.height, ...Main.panelManager.getPanelsInMonitor(m.index).map(p => p && [p.panelPosition, p.height, p._autohideSettings])]); }
    open() {
        if (this.isOpen) return;
        const mon = this.monitor;
        if (this.deck && (this.deck.mon.index != mon.index || this.deck.fits != this.fits(mon))) this.drop();
        const turn = !!this.closing;
        this.closing = null;
        this.stopPreparing();
        if (!this.deck) this.make(mon);
        const deck = this.deck;
        if (turn) { deck.root.remove_all_transitions(); deck.page = 0; deck.entry.set_text(''); }
        this.shade.x = 0;
        this.shade.set_size(global.stage.width, global.stage.height);
        Main.uiGroup.set_child_above_sibling(this.shade, null);
        this.shade.show();
        // as a popup, or Cinnamon 6.8 keeps the shortcut that closes it to itself
        if (!Main.pushModal(this.shade, undefined, undefined, Cinnamon.ActionMode ? Cinnamon.ActionMode.POPUP : undefined)) { this.shade.hide(); deck.root.set({opacity: 255, translation_y: 0, scale_x: 1, scale_y: 1}); return; }
        this.active = true;
        this.actor.add_style_pseudo_class('active');
        deck.opened(true, turn);
    }
    make(mon, keep) {
        if (!this.shade) {
            this.shade = new St.Widget({reactive: true, visible: false, x: 0, y: 0});
            this.shade.connect('captured-event', (a, e) => this.deck && this.active ? this.deck.event(a, e) : Clutter.EVENT_PROPAGATE);
            Main.uiGroup.add_actor(this.shade);
        }
        this.deck = new Deck(this, mon, keep);
    }
    // Builds the menu while nothing else is going on, so the first press after a start or a change doesn't wait for it.
    prepare(wait) {
        this.stopPreparing();
        this.soon = GLib.timeout_add(GLib.PRIORITY_LOW, wait, () => {
            this.soon = 0;
            if (this.deck || !this.actor.get_stage()) return GLib.SOURCE_REMOVE;
            this.make(this.monitor);
            this.deck.search();
            this.deck.warm();
            // icons load when first shown, so show it for a moment beyond the edge of the screen
            this.shade.x = -3 * global.stage.width;
            this.shade.show();
            this.soon = GLib.timeout_add(GLib.PRIORITY_LOW, 700, () => { this.soon = 0; this.shade.hide(); this.shade.x = 0; return GLib.SOURCE_REMOVE; });
            return GLib.SOURCE_REMOVE;
        });
    }
    // Three openings in a row with hardly any pictures in between: this computer can't show the movement, so it only costs
    // time. The menu then appears at once, and now and then tries again in case the computer was just busy.
    watched(frames) {
        this.late = frames < 5 ? (this.late || 0) + 1 : 0;
        this.slow = this.late >= 3;
        this.skipped = 0;
    }
    keepsUp(opening) { return !this.slow || opening && ++this.skipped > 12; }
    stopPreparing() { if (this.soon) GLib.source_remove(this.soon); this.soon = 0; }
    close() {
        if (!this.isOpen) return;
        this.active = false;
        const deck = this.deck;
        deck.closed();
        Main.popModal(this.shade);
        this.actor.remove_style_pseudo_class('active');
        this.closing = () => {
            this.closing = null;
            this.shade.hide();
            if (!deck.root) return;
            deck.root.remove_all_transitions();
            deck.root.set({opacity: 255, translation_y: 0, scale_x: 1, scale_y: 1});
            deck.page = 0;
            deck.entry.set_text('');
            deck.trim();
        };
        deck.play(false, () => { if (this.closing) this.closing(); });
    }
    drop() {
        if (this.isOpen) { this.refresh(); return; }
        if (this.closing) this.closing();
        if (this.shade) this.shade.hide();
        if (this.deck) this.deck.destroy();
        this.deck = null;
        if (!this.gone) this.prepare(800);
    }
    // Redraw after a setting changes; if the menu is open it stays open.
    refresh() {
        if (this.redo) return;
        this.redo = GLib.idle_add(GLib.PRIORITY_DEFAULT, () => {
            this.redo = 0;
            if (!this.isOpen) { this.drop(); return GLib.SOURCE_REMOVE; }
            const d = this.deck, keep = {query: d.query, page: d.page, byMouse: d.byMouse, panel: !!d.panel}, mon = d.mon;
            const began = GLib.get_monotonic_time(), drag = this.sliding ? d.drag : null;
            if (drag) d.drag = null;      // a slider being moved goes on in the new one
            global.stage.set_key_focus(this.shade);
            d.destroy();
            this.make(mon, keep);
            this.deck.drag = drag;
            this.deck.opened(false);
            this.took = (GLib.get_monotonic_time() - began) / 1000;
            return GLib.SOURCE_REMOVE;
        });
    }
    // The value of a slider's setting, also while it is being moved
    now(prop) { return this.sliding && this.sliding.prop == prop ? this.sliding.v : sane(this[prop], prop); }
    change(prop, value) { if (this[prop] === value) return; this[prop] = value; if (prop == 'look') this.swapLook(); this.refresh(); }
    // Takes over what was chosen before the sliders came, for both looks.
    carryOver() {
        const s = this.settings, kept = s.getValue('looks') || {}, old = Object.keys(WERE);
        for (const k of old) {
            const [to, now] = WERE[k], v = now[s.getValue(k)];
            if (v == null) continue;
            s.setValue(to, v);
            s.setValue(k, '');
            if (k == 'icon-size' && s.getValue('apps-as') == 'list') s.setValue('apps-as', 'columns');      // what the list was then
        }
        let some = false;
        for (const look of ['calm', 'full']) for (const k of old) if (kept[look] && k in kept[look]) {
            const [to, now] = WERE[k], v = now[kept[look][k]];
            if (v != null) kept[look][to] = v;
            if (k == 'icon-size' && kept[look]['apps-as'] == 'list') kept[look]['apps-as'] = 'columns';
            delete kept[look][k];
            some = true;
        }
        if (some) s.setValue('looks', JSON.parse(JSON.stringify(kept)));
    }
    // Calm and Detailed each have their own settings. Those of the look in use are in the normal places, the other look's
    // are kept in 'looks' until it is chosen. At the very first start both get what is set then.
    swapLook() {
        const s = this.settings, kept = s.getValue('looks') || {}, now = this.look == 'full' ? 'full' : 'calm', other = now == 'full' ? 'calm' : 'full';
        if (kept.now == now) return;
        const next = kept.now && kept[now];
        s.setValue('looks', {now, [other]: Object.fromEntries(this.own.map(k => [k, s.getValue(k)]))});
        if (next) for (const k of this.own) s.setValue(k, k in next ? next[k] : s.getDefaultValue(k));      // what came later starts as in a new menu
    }
    resize(w, h) { this.winW = w; this.winH = h; this.refresh(); }
    size(d) {
        const i = SIZES.reduce((b, v, j) => Math.abs(v - this.textSize) < Math.abs(SIZES[b] - this.textSize) ? j : b, 0);
        this.change('textSize', SIZES[clamp(i + d, 0, SIZES.length - 1)]);
    }

    // ---- actions
    run(argv) { this.close(); Util.spawn(argv); }
    toDesktop(path) {
        const src = Gio.File.new_for_path(path), dst = Gio.File.new_for_path(FileUtils.getUserDesktopDir() + '/' + src.get_basename());
        const fail = e => global.logWarning('Arc Deck: ' + e.message);
        src.read_async(GLib.PRIORITY_DEFAULT, null, (f, res) => {
            try {
                const from = f.read_finish(res);
                // fails if there is one already, so nothing on the desktop is overwritten
                dst.create_async(Gio.FileCreateFlags.NONE, GLib.PRIORITY_DEFAULT, null, (d, made) => {
                    try {
                        d.create_finish(made).splice_async(from, Gio.OutputStreamSpliceFlags.CLOSE_SOURCE | Gio.OutputStreamSpliceFlags.CLOSE_TARGET, GLib.PRIORITY_DEFAULT, null, (o, done) => {
                            try { o.splice_finish(done); this.runnable(dst, fail); } catch (e) { fail(e); }
                        });
                    } catch (e) { fail(e); }
                });
            } catch (e) { fail(e); }
        });
    }
    runnable(file, fail) {
        const info = new Gio.FileInfo();
        info.set_attribute_uint32('unix::mode', 0o755);
        file.set_attributes_async(info, Gio.FileQueryInfoFlags.NONE, GLib.PRIORITY_DEFAULT, null, (f, res) => { try { f.set_attributes_finish(res); } catch (e) { fail(e); } });
    }
    lock() {
        this.close();
        if (Main.screensaverController) { Main.screensaverController.lockScreen(true); return; }
        // before Cinnamon 6.8
        if (new Gio.Settings({schema_id: 'org.cinnamon.desktop.screensaver'}).get_boolean('ask-for-away-message')) Util.spawn(['cinnamon-screensaver-lock-dialog']);
        else new imports.misc.screenSaver.ScreenSaverProxy().LockRemote('');
    }
    get session() { return this._sm || (this._sm = new GnomeSession.SessionManager()); }
    logout() { this.close(); this.session.LogoutRemote(0); }
    power() { this.close(); this.session.ShutdownRemote(); }

    on_applet_clicked() { this.toggle(); }
    on_orientation_changed(o) { this.orientation = o; this.close(); this.drop(); }
    on_applet_removed_from_panel() {
        this.gone = true;
        this.stopPreparing();
        this.close();
        this.unwatchPhoto();
        this.sig.disconnectAllSignals();
        if (this.claim) { GLib.source_remove(this.claim); this.claim = 0; }
        this.releaseKeys();
        if (this.redo) { GLib.source_remove(this.redo); this.redo = 0; }
        this.drop();
        if (this.shade) this.shade.destroy();
        this.shade = null;
        this.settings.finalize();
    }
}

function main(metadata, orientation, panelHeight, instanceId) {
    return new ArcDeckApplet(metadata, orientation, panelHeight, instanceId);
}
