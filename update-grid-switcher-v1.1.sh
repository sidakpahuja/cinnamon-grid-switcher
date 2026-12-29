#!/usr/bin/env bash
set -euo pipefail
uuid='grid-switcher@sidak'
dir="$HOME/.local/share/cinnamon/extensions/$uuid"
mkdir -p "$dir"
if [ -f "$dir/extension.js" ]; then cp "$dir/extension.js" "$dir/extension.js.v1.bak"; fi
cat > "$dir/metadata.json" <<'JSON'
{"uuid":"grid-switcher@sidak","name":"Grid Window Switcher","description":"Adaptive grid for the native thumbnail Alt+Tab switcher","cinnamon-version":["6.6"],"version":2}
JSON
cat > "$dir/extension.js" <<'JS'
const Clutter = imports.gi.Clutter;
const St = imports.gi.St;
const WindowUtils = imports.misc.windowUtils;
const Classic = imports.ui.appSwitcher.classicSwitcher;
let saved = null;
function init() {}
function enable() {
    if (saved) return;
    const p = Classic.AppList.prototype;
    const names = ['_init','_getPreferredWidth','_getPreferredHeight','_allocate','highlight'];
    saved = names.map(k => [k, Object.getOwnPropertyDescriptor(p,k), p[k]]);
    const original = k => saved.find(x=>x[0]===k)[2];
    function grid(o) {
        const n = Math.max(1,o._items.length);
        const cols = Math.ceil(Math.sqrt(n));
        const rows = Math.ceil(n/cols);
        const w = Math.floor(o._activeMonitor.width*.85);
        const h = Math.floor(o._activeMonitor.height*.82);
        return {n,cols,rows,w,h,gap:Math.round(12*global.ui_scale)};
    }
    p._init = function(windows, thumbnails, monitor) {
        original('_init').apply(this,arguments);
        this._gridMode = thumbnails;
        if (thumbnails) {
            for (const item of this._items) item.set_style("background-color: rgba(40,46,58,0.95); border: 2px solid transparent; border-radius: 12px; padding: 6px;");
        }
        if (thumbnails) this.actor.set_style('background-color: rgba(18, 21, 29, 0.98); border-radius: 18px; padding: 14px;');
    };
    p._getPreferredWidth = function(actor, height, alloc) {
        if (!this._gridMode) return original('_getPreferredWidth').apply(this,arguments);
        const g=grid(this); this._minSize=0;
        alloc.min_size=alloc.natural_size=g.w;
    };
    p._getPreferredHeight = function(actor,width,alloc) {
        if (!this._gridMode) return original('_getPreferredHeight').apply(this,arguments);
        const g=grid(this);
        const cellW=(g.w-(g.cols-1)*g.gap)/g.cols;
        const cellH=(g.h-(g.rows-1)*g.gap)/g.rows;
        const pw=Math.max(16,Math.floor(cellW-40*global.ui_scale));
        const ph=Math.max(16,Math.floor(cellH-70*global.ui_scale));
        for (const icon of this.icons) {
            if (icon.icon) continue;
            icon.icon = new St.Widget();
            const clones = WindowUtils.createWindowClone(icon.window,pw,ph,true,true);
            let right=0,bottom=0;
            for (const clone of clones) {
                const [w,h]=clone.actor.get_size();
                right=Math.max(right,clone.x+w); bottom=Math.max(bottom,clone.y+h);
            }
            for (const clone of clones) {
                icon.icon.add_actor(clone.actor);
                clone.actor.set_position(clone.x+Math.max(0,(pw-right)/2),clone.y+Math.max(0,(ph-bottom)/2));
            }
            icon._iconBin.set_size(pw,ph);
            icon._iconBin.child=icon.icon;
            icon.label.clutter_text.set_ellipsize(imports.gi.Pango.EllipsizeMode.END);
            icon.label.set_width(pw);
        }
        alloc.min_size=alloc.natural_size=g.h;
    };
    p._allocate = function(actor,box,flags) {
        if (!this._gridMode) return original('_allocate').apply(this,arguments);
        const g=grid(this), w=box.x2-box.x1,h=box.y2-box.y1;
        const cw=Math.max(1,Math.floor((w-(g.cols-1)*g.gap)/g.cols));
        const ch=Math.max(1,Math.floor((h-(g.rows-1)*g.gap)/g.rows));
        for(let i=0;i<this._items.length;i++) {
            const row=Math.floor(i/g.cols), col=i%g.cols;
            const num=Math.min(g.cols,g.n-row*g.cols);
            const x=Math.floor((w-num*cw-(num-1)*g.gap)/2)+col*(cw+g.gap);
            const y=row*(ch+g.gap);
            const b=new Clutter.ActorBox();
            b.x1=x;b.x2=x+cw;b.y1=y;b.y2=y+ch;
            this._items[i].allocate(b,flags);
        }
        this._clipBin.remove_clip();
    };
    p.highlight=function(index,outline) {
        if (!this._gridMode) return original('highlight').apply(this,arguments);
        if(this._items[this._highlighted]) {
            this._items[this._highlighted].set_style("background-color: rgba(40,46,58,0.95); border: 2px solid transparent; border-radius: 12px; padding: 6px;");
        }
        this._highlighted=index;
        if(this._items[index]) this._items[index].set_style("background-color: rgba(48,58,75,0.98); border: 2px solid #82b5ff; border-radius: 12px; padding: 6px;");
    };
}
function disable() {
    if (!saved) return;
    const p=Classic.AppList.prototype;
    for(const [k,d] of saved) { if(d) Object.defineProperty(p,k,d); else delete p[k]; }
    saved=null;
}
JS
printf '\nInstalled. Open System Settings > Extensions and enable Grid Window Switcher.\n'
gsettings set org.cinnamon alttab-switcher-style 'thumbnails'
