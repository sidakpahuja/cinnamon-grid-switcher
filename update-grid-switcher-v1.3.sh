#!/usr/bin/env bash
set -euo pipefail
D="$HOME/.local/share/cinnamon/extensions/grid-switcher@sidak"
test -f "$D/extension.js"
cp -a "$D" "$HOME/grid-switcher-before-v1.3-$(date +%s)"
cp "$D/extension.js" "$D/extension.js.pre-v1.3"
cat > "$D/extension.js" <<'JS'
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
        this._gridCloseButtons = [];
        if (thumbnails) {
            try {
                for (let i = 0; i < this._items.length; i++) {
                    const win = windows[i];
                    const close = new St.Button({label: '×', reactive: true, can_focus: false,
                        style: 'background-color: #343c49; color: white; border-radius: 12px; font-size: 18px; padding: 0;'});
                    close.connect('notify::hover', () => {
                        close.set_style('background-color: '+(close.hover?'#c42b35':'#343c49')+'; color: white; border-radius: 12px; font-size: 18px; padding: 0;');
                    });
                    close.connect('clicked', () => { if (win.can_close()) win.delete(global.get_current_time()); });
                    this._list.add_actor(close);
                    this._gridCloseButtons.push(close);
                }
            } catch(e) { global.logError(e); }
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
            try {
                const close = this._gridCloseButtons[i];
                if (close) {
                    const size = Math.min(cw,ch,Math.round(26*global.ui_scale));
                    const inset = Math.round(8*global.ui_scale);
                    const cb = new Clutter.ActorBox();
                    cb.x2 = x+cw-inset; cb.x1 = cb.x2-size;
                    cb.y1 = y+inset; cb.y2 = cb.y1+size;
                    close.allocate(cb,flags);
                }
            } catch(e) { global.logError(e); }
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
printf 'Installed v1.3. Restart Cinnamon and enable extension.\n'
