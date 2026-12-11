import Adw from 'gi://Adw';
import Gtk from 'gi://Gtk';
import GLib from 'gi://GLib';
import {ExtensionPreferences} from 'resource:///org/gnome/Shell/Extensions/js/extensions/prefs.js';

const INTERVALS = [1, 2, 3, 4, 5];
const DEFAULT_TRIGGER = [80, 100, 'CPU load above 80% for more than 100 seconds'];

export default class CPUlyPreferences extends ExtensionPreferences {
    fillPreferencesWindow(window) {
        const settings = this.getSettings();
        window._settings = settings;

        const page = new Adw.PreferencesPage();
        window.add(page);

        const general = new Adw.PreferencesGroup({title: 'General'});
        page.add(general);

        const interval = new Adw.ComboRow({
            title: 'Update interval',
            model: Gtk.StringList.new(INTERVALS.map(s => `${s} s`)),
        });
        interval.selected = Math.max(0, INTERVALS.indexOf(settings.get_uint('interval')));
        interval.connect('notify::selected', () => settings.set_uint('interval', INTERVALS[interval.selected]));
        general.add(interval);

        const addButton = new Gtk.Button({
            icon_name: 'list-add-symbolic',
            tooltip_text: 'Add trigger',
            valign: Gtk.Align.CENTER,
            css_classes: ['flat'],
        });
        const group = new Adw.PreferencesGroup({
            title: 'Triggers',
            description: 'Notify when CPU load stays above the threshold for the given time',
            header_suffix: addButton,
        });
        page.add(group);

        const items = [];
        const save = () => settings.set_value('triggers',
            new GLib.Variant('a(uus)', items.map(i => [i.threshold.value, i.duration.value, i.message.text])));

        const addRow = ([threshold, duration, message]) => {
            const row = new Adw.ExpanderRow();
            const item = {
                row,
                threshold: new Adw.SpinRow({
                    title: 'Threshold, %',
                    adjustment: new Gtk.Adjustment({lower: 1, upper: 99, step_increment: 1, value: threshold}),
                }),
                duration: new Adw.SpinRow({
                    title: 'Duration, s',
                    adjustment: new Gtk.Adjustment({lower: 1, upper: 86400, step_increment: 10, value: duration}),
                }),
                message: new Adw.EntryRow({title: 'Message', text: message}),
            };
            const title = () => {
                row.title = `Above ${item.threshold.value}% for ${item.duration.value} s`;
                row.subtitle = GLib.markup_escape_text(item.message.text, -1);
            };
            const update = () => {
                title();
                save();
            };
            item.threshold.connect('notify::value', update);
            item.duration.connect('notify::value', update);
            item.message.connect('changed', update);

            const remove = new Gtk.Button({label: 'Remove trigger', halign: Gtk.Align.END, margin_top: 6, margin_bottom: 6, margin_end: 6, css_classes: ['destructive-action']});
            remove.connect('clicked', () => {
                items.splice(items.indexOf(item), 1);
                group.remove(row);
                save();
            });

            row.add_row(item.threshold);
            row.add_row(item.duration);
            row.add_row(item.message);
            row.add_row(remove);
            title();
            items.push(item);
            group.add(row);
            return row;
        };

        for (const t of settings.get_value('triggers').deepUnpack())
            addRow(t);

        addButton.connect('clicked', () => {
            addRow(DEFAULT_TRIGGER).expanded = true;
            save();
        });

        const about = new Adw.PreferencesGroup({title: 'About'});
        page.add(about);
        const link = new Adw.ActionRow({title: 'CPUly on GitHub', subtitle: this.metadata.url, activatable: true});
        link.add_suffix(new Gtk.Image({icon_name: 'adw-external-link-symbolic'}));
        link.connect('activated', () => new Gtk.UriLauncher({uri: this.metadata.url}).launch(window, null, null));
        about.add(link);
    }
}
