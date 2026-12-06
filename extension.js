const { Gio, GLib, St } = imports.gi;
const Main = imports.ui.main;
const PanelMenu = imports.ui.panelMenu;
const PopupMenu = imports.ui.popupMenu;
const ExtensionUtils = imports.misc.extensionUtils;
const Me = ExtensionUtils.getCurrentExtension();

class Extension {
    enable() {
        this._alive = true;
        this._busy = false;
        this._polling = false;
        this._updating = false;
        this._generation = 0;
        this._button = new PanelMenu.Button(0.0, 'Spotify AdBlock', false);
        this._icon = new St.Icon({ icon_name: 'audio-x-generic-symbolic', style_class: 'system-status-icon' });
        this._button.add_child(this._icon);
        this._status = new PopupMenu.PopupMenuItem('Checking Spotify…', { reactive: false });
        this._button.menu.addMenuItem(this._status);
        this._toggle = new PopupMenu.PopupSwitchMenuItem('Enable ad blocking', false);
        this._button.menu.addMenuItem(this._toggle);
        this._toggle.connect('toggled', (_item, state) => {
            if (!this._updating) this._action('mode', state ? 'on' : 'off');
        });
        this._button.menu.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());
        this._launch = this._item('Launch Spotify', 'launch');
        this._restart = this._item('Restart Spotify', 'restart');
        this._stop = this._item('Stop Spotify', 'stop');
        this._button.menu.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());
        this._button.menu.addAction('Open launch log', () => {
            const path = GLib.build_filenamev([GLib.get_user_cache_dir(), 'spotify-adblock-gnome', 'spotify.log']);
            try { Gio.AppInfo.launch_default_for_uri(Gio.File.new_for_path(path).get_uri(), null); }
            catch (e) { Main.notify('Spotify AdBlock', 'No launch log available yet.'); }
        });
        Main.panel.addToStatusArea(Me.metadata.uuid, this._button);
        this._sensitive(false);
        this._refresh();
        this._timer = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, 5, () => {
            this._refresh();
            return GLib.SOURCE_CONTINUE;
        });
        this._button.menu.connect('open-state-changed', (_menu, open) => { if (open) this._refresh(); });
    }

    _item(label, action) {
        const item = new PopupMenu.PopupMenuItem(label);
        item.connect('activate', () => this._action(action));
        this._button.menu.addMenuItem(item);
        return item;
    }

    _sensitive(ready, running = false, backend = false) {
        this._toggle.setSensitive(ready && backend);
        this._launch.setSensitive(ready && !running);
        this._restart.setSensitive(ready);
        this._stop.setSensitive(ready && running);
    }

    _run(args, done) {
        try {
            const process = Gio.Subprocess.new(['/bin/bash', `${Me.path}/scripts/control.sh`, ...args],
                Gio.SubprocessFlags.STDOUT_PIPE | Gio.SubprocessFlags.STDERR_PIPE);
            process.communicate_utf8_async(null, null, (proc, result) => {
                if (!this._alive) return;
                try {
                    const [, out, err] = proc.communicate_utf8_finish(result);
                    done(proc.get_successful(), (out || '').trim(), (err || '').trim());
                } catch (e) { done(false, '', String(e)); }
            });
        } catch (e) { if (this._alive) done(false, '', String(e)); }
    }

    _refresh() {
        if (!this._alive || this._busy || this._polling) return;
        this._polling = true;
        const generation = this._generation;
        this._run(['status'], (ok, out, err) => {
            this._polling = false;
            if (this._busy || generation !== this._generation) { this._refresh(); return; }
            if (!ok) {
                this._status.label.text = 'Status unavailable';
                this._sensitive(false);
                return;
            }
            const [mode, state, backend] = out.split(' ');
            const running = state === 'running';
            this._updating = true;
            this._toggle.setToggleState(mode === 'on');
            this._updating = false;
            this._status.label.text = `${running ? 'Spotify running' : 'Spotify stopped'} · ${backend === 'ready' ? (mode === 'on' ? 'Mode: ON' : 'Mode: OFF') : 'Backend missing'}`;
            this._icon.set_style_class_name('system-status-icon' + (mode === 'on' && backend === 'ready' ? ' spotify-adblock-on' : ''));
            this._sensitive(true, running, backend === 'ready');
        });
    }

    _action(...args) {
        if (this._busy) return;
        this._busy = true;
        this._generation++;
        this._sensitive(false);
        this._status.label.text = 'Applying…';
        this._run(args, (ok, out, err) => {
            this._busy = false;
            if (!ok) Main.notify('Spotify AdBlock', err || out || 'Action failed. Check the launch log.');
            this._refresh();
        });
    }

    disable() {
        this._alive = false;
        if (this._timer) GLib.source_remove(this._timer);
        this._timer = 0;
        if (this._button) this._button.destroy();
        this._button = null;
    }
}

function init() { return new Extension(); }
