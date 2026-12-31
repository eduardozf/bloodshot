// The three things only GNOME Shell itself can do for Bloodshot on Wayland:
//  - show the screen as it was the moment a capture began, so that nothing on it can vanish;
//  - hear the shortcuts while one of the desktop's own menus is open, when no program gets them;
//  - tell which monitor the pointer is on, which X isn't told in the overview or while a button is held.
// Nothing here hands out a picture. It works without this, too, only without these three.
import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import Meta from 'gi://Meta';
import Shell from 'gi://Shell';
import St from 'gi://St';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import 'resource:///org/gnome/shell/ui/screenshot.js';

const PATH = '/io/bloodshot/Still';
const FACE = `<node><interface name="io.bloodshot.Still">
  <method name="Hold"><arg type="b" direction="out"/></method>
  <method name="Release"/>
  <method name="Ready"><arg type="b" direction="out"/></method>
  <method name="Monitor"><arg type="u" direction="out"/><arg type="u" direction="out"/><arg type="u" direction="out"/><arg type="u" direction="out"/></method>
</interface></node>`;
const KEYS = 'org.gnome.settings-daemon.plugins.media-keys';
const OWN = ['Bloodshot', 'Bloodshot message', 'Bloodshot preview', 'Bloodshot menu'];
const MENUS = [Meta.WindowType.MENU, Meta.WindowType.DROPDOWN_MENU, Meta.WindowType.POPUP_MENU, Meta.WindowType.COMBO];
const MODS = {
    shift: Clutter.ModifierType.SHIFT_MASK, control: Clutter.ModifierType.CONTROL_MASK, ctrl: Clutter.ModifierType.CONTROL_MASK,
    primary: Clutter.ModifierType.CONTROL_MASK, alt: Clutter.ModifierType.MOD1_MASK, super: Clutter.ModifierType.MOD4_MASK,
};
const ANY = Object.values(MODS).reduce((a, b) => a | b);

export default class Bloodshot extends Extension {
    enable() {
        this._keys = new Gio.Settings({schema_id: KEYS});
        this._bus = Gio.DBusExportedObject.wrapJSObject(FACE, this);
        this._bus.export(Gio.DBus.session, PATH);
        // A menu that opens takes the keyboard. Only then is it worth hearing every event.
        global.stage.connectObject('notify::key-focus', () => {
            this._soon ||= GLib.idle_add(GLib.PRIORITY_DEFAULT, () => {
                this._soon = 0;
                this._listen(Main.actionMode === Shell.ActionMode.POPUP);
                return GLib.SOURCE_REMOVE;
            });
        }, this);
        // Never over a locked screen, nor stretched over other monitors.
        Main.sessionMode.connectObject('updated', () => this._drop(), this);
        Main.layoutManager.connectObject('monitors-changed', () => this._drop(), this);
    }

    disable() {
        global.stage.disconnectObject(this);
        if (this._soon)
            GLib.source_remove(this._soon);
        this._soon = 0;
        this._listen(false);
        Main.sessionMode.disconnectObject(this);
        Main.layoutManager.disconnectObject(this);
        this._drop();
        this._bus.unexport();
        this._bus = null;
        this._keys = null;
        this._keyboard = null;
    }

    // Bloodshot's own shortcuts, as they are set in GNOME right now.
    _shortcuts() {
        return this._keys.get_strv('custom-keybindings').map(path => {
            const s = new Gio.Settings({schema_id: `${KEYS}.custom-keybinding`, path});
            const command = s.get_string('command');
            const binding = s.get_string('binding');
            const mods = [...binding.matchAll(/<(\w+)>/g)].reduce((m, [, name]) => m | (MODS[name.toLowerCase()] ?? 0), 0);
            return {command, mods, key: Clutter[`KEY_${binding.replace(/<\w+>/g, '')}`]};
        }).filter(s => s.key && /(^|\/)bloodshot(\s|$)/.test(s.command));
    }

    _listen(on) {
        if (on && !this._filter)
            this._filter = Clutter.Event.add_filter(global.stage, event => this._heard(event));
        if (!on && this._filter) {
            Clutter.Event.remove_filter(this._filter);
            this._filter = 0;
        }
    }

    // GNOME passes no shortcuts on while a menu of its own is open. The menu gets to see them.
    _heard(event) {
        if (event.type() !== Clutter.EventType.KEY_PRESS || Main.actionMode !== Shell.ActionMode.POPUP)
            return Clutter.EVENT_PROPAGATE;
        const mods = event.get_state() & ANY;
        const hit = this._shortcuts().find(s => s.key === event.get_key_symbol() && s.mods === mods);
        if (!hit)
            return Clutter.EVENT_PROPAGATE;
        this._hold().then(() => GLib.spawn_command_line_async(hit.command)).catch(logError);
        return Clutter.EVENT_STOP;
    }

    // Shows the screen as it is now until it's let go. Answers once it does.
    _hold() {
        this._taking ??= this._take().finally(() => { this._taking = null; });
        return this._taking;
    }

    async _take() {
        if (this._cover)
            return true;
        // Bloodshot's windows from the capture before may still be going.
        const own = [global.window_group, global.top_window_group].flatMap(g => g.get_children())
            .filter(w => w.visible && w.meta_window?.get_wm_class() === 'Bloodshot' && OWN.includes(w.meta_window.title));
        const back = new Set(own);
        const watched = own.map(w => [w, w.connect('destroy', () => back.delete(w))]);
        own.forEach(w => w.hide());
        let content;
        try {
            [content] = await new Shell.Screenshot().screenshot_stage_to_content();
        } finally {
            watched.filter(([w]) => back.has(w)).forEach(([w, id]) => {
                w.disconnect(id);
                w.show();
            });
        }
        if (!this._bus || Main.sessionMode.isLocked)
            return false;
        this._cover = new Clutter.Actor({content, width: global.stage.width, height: global.stage.height});
        Main.uiGroup.insert_child_below(this._cover, global.top_window_group);
        // Should nobody turn up for it.
        this._until(2);
        await this._clear();
        return this._cover !== null;
    }

    // Behind the picture, closes what would keep the mouse and the keyboard from the picker.
    async _clear() {
        const looks = St.Settings.get();
        looks.inhibit_animations();
        Main.layoutManager.emit('system-modal-opened');
        if (Main.overview.visible)
            Main.overview.hide();
        looks.uninhibit_animations();
        // A program's open menu takes the next click for itself, wherever that lands. Submenus close
        // one by one.
        for (let i = 0; i < 6 && this._menuOpen(); i++) {
            this._keyboard ??= (Clutter.get_default_backend?.() ?? global.stage.get_context().get_backend()).get_default_seat().create_virtual_device(Clutter.InputDeviceType.KEYBOARD_DEVICE);
            this._keyboard.notify_keyval(GLib.get_monotonic_time(), Clutter.KEY_Escape, Clutter.KeyState.PRESSED);
            this._keyboard.notify_keyval(GLib.get_monotonic_time(), Clutter.KEY_Escape, Clutter.KeyState.RELEASED);
            for (let ms = 0; ms < 60 && this._menuOpen(); ms += 5)
                await new Promise(done => GLib.timeout_add(GLib.PRIORITY_DEFAULT, 5, () => (done(), GLib.SOURCE_REMOVE)));
        }
    }

    _menuOpen() {
        return global.get_window_actors().some(({visible, meta_window: w}) => visible && MENUS.includes(w.window_type) && w.get_wm_class() !== 'Bloodshot');
    }

    _until(seconds) {
        if (this._timer)
            GLib.source_remove(this._timer);
        this._timer = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, seconds, () => {
            this._timer = 0;
            this._drop();
            return GLib.SOURCE_REMOVE;
        });
    }

    _drop() {
        if (this._timer)
            GLib.source_remove(this._timer);
        this._timer = 0;
        if (this._watch)
            Gio.bus_unwatch_name(this._watch);
        this._watch = 0;
        this._cover?.destroy();
        this._cover = null;
    }

    HoldAsync(_args, invocation) {
        const sender = invocation.get_sender();
        this._hold().then(on => {
            if (on) {
                // Whatever happens to Bloodshot, the screen comes back.
                this._until(120);
                this._watch ||= Gio.bus_watch_name(Gio.BusType.SESSION, sender, Gio.BusNameWatcherFlags.NONE, null, () => this._drop());
            }
            invocation.return_value(new GLib.Variant('(b)', [on]));
        }).catch(e => {
            logError(e);
            invocation.return_value(new GLib.Variant('(b)', [false]));
        });
    }

    Ready() {
        return true;
    }

    Release() {
        this._drop();
    }

    // The middle of the monitor the pointer is on, and the size of the whole desktop to go by: X may
    // count in other pixels. Any program can ask, so where on it the pointer is stays in here.
    Monitor() {
        const {x, y, width, height} = Main.layoutManager.currentMonitor;
        return [x + width / 2, y + height / 2, global.stage.width, global.stage.height].map(Math.floor);
    }
}
