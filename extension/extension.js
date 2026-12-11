import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import St from 'gi://St';
import Clutter from 'gi://Clutter';
import GObject from 'gi://GObject';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';

const STAT = Gio.File.new_for_path('/proc/stat');
const DECODER = new TextDecoder();

function readCpu() {
    const stream = STAT.read(null);
    const bytes = stream.read_bytes(512, null);
    stream.close(null);
    const text = DECODER.decode(bytes.toArray());
    const f = text.slice(5, text.indexOf('\n')).trim().split(/\s+/, 8).map(Number);
    const idle = f[3] + f[4];
    let total = 0;
    for (const v of f)
        total += v;
    return [total, idle];
}

const Indicator = GObject.registerClass(
class Indicator extends PanelMenu.Button {
    _init(onClick) {
        super._init(0.0, 'CPUly', true);
        this._onClick = onClick;
        this._label = new St.Label({text: '--%', y_align: Clutter.ActorAlign.CENTER});
        this.add_child(this._label);
    }

    vfunc_event(event) {
        const type = event.type();
        if (type === Clutter.EventType.BUTTON_PRESS || type === Clutter.EventType.TOUCH_BEGIN) {
            this._onClick();
            return Clutter.EVENT_STOP;
        }
        return Clutter.EVENT_PROPAGATE;
    }

    setLoad(load) {
        const text = `${load}%`;
        if (this._label.text !== text)
            this._label.text = text;
    }
});

export default class CPUlyExtension extends Extension {
    enable() {
        this._settings = this.getSettings();
        this._indicator = new Indicator(() => this.openPreferences());
        Main.panel.addToStatusArea(this.uuid, this._indicator);
        this._loadTriggers();
        [this._total, this._idle] = readCpu();
        this._settingsIds = [
            this._settings.connect('changed::interval', () => this._start()),
            this._settings.connect('changed::triggers', () => this._loadTriggers()),
        ];
        this._start();
    }

    disable() {
        this._stop();
        for (const id of this._settingsIds)
            this._settings.disconnect(id);
        this._settingsIds = null;
        this._settings = null;
        this._triggers = null;
        this._indicator.destroy();
        this._indicator = null;
    }

    _start() {
        this._stop();
        this._timer = GLib.timeout_add_seconds(GLib.PRIORITY_LOW, this._settings.get_uint('interval'), () => {
            this._tick();
            return GLib.SOURCE_CONTINUE;
        });
    }

    _stop() {
        if (this._timer) {
            GLib.source_remove(this._timer);
            this._timer = 0;
        }
    }

    _loadTriggers() {
        this._triggers = this._settings.get_value('triggers').deepUnpack()
            .map(([threshold, duration, message]) => ({threshold, duration, message, since: 0, fired: false}));
    }

    _tick() {
        const [total, idle] = readCpu();
        const dt = total - this._total;
        const load = dt > 0 ? Math.round(100 * (dt - (idle - this._idle)) / dt) : 0;
        this._total = total;
        this._idle = idle;
        this._indicator.setLoad(load);

        const now = GLib.get_monotonic_time() / 1000000;
        for (const t of this._triggers) {
            if (load <= t.threshold) {
                t.since = 0;
                t.fired = false;
            } else if (!t.since) {
                t.since = now;
            } else if (!t.fired && now - t.since >= t.duration) {
                t.fired = true;
                Main.notify('CPU load', t.message);
            }
        }
    }
}
