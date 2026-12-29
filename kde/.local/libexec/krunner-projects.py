"""KRunner actions for main checkouts and linked worktrees. No shell input."""
from pathlib import Path
from time import monotonic
import os
import subprocess

import dbus
import dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib

HOME = Path.home()
SOURCE = HOME / 'src'
ROOTS = (SOURCE, HOME / 'Projects', HOME / '.t3/worktrees')
SERVICE = 'local.graphite.Projects'
API = 'org.kde.krunner1'
TOOLS = {
    'repo': ('VS Code', 'vscode'),
    'term': ('Ghostty', 'com.mitchellh.ghostty'),
    'folder': ('Dolphin', 'system-file-manager'),
}


def line(path):
    if path.is_symlink() or not path.is_file():
        return ''
    with path.open(encoding='utf-8') as f:
        return f.readline(4096).rstrip('\r\n')


def inventory():
    projects = {}
    for folder in [*SOURCE.glob('*'), HOME / '.dotfiles']:
        git = folder / '.git'
        if folder.is_symlink() or not git.exists() or git.is_symlink():
            continue
        name = folder.name.lstrip('.')
        projects[folder] = (name, '', '')
        # Follow local Git registrations only. Ignore missing, moved and temporary trees.
        for admin in (git / 'worktrees').glob('*'):
            try:
                marker = Path(line(admin / 'gitdir'))
                if marker.name != '.git' or not marker.is_absolute():
                    continue
                path = marker.parent.resolve()
                if not any(path.is_relative_to(base) for base in ROOTS):
                    continue
                if path in projects or line(path / '.git') != f'gitdir: {admin}':
                    continue
                branch = line(admin / 'HEAD').removeprefix('ref: refs/heads/')
                projects[path] = (name, path.name, branch)
            except (OSError, UnicodeError, ValueError, RuntimeError):
                continue
    return projects


def results(query, projects):
    parts = query.casefold().split()
    if not parts or parts[0] not in TOOLS:
        return []
    tool, *words = parts
    if not words and tool != 'repo':
        return []
    app, icon = TOOLS[tool]
    options = dbus.Array([key for key in TOOLS if key != tool], signature='s')
    hits = []
    for path, (name, tree, branch) in projects.items():
        key = name.casefold()
        text = ' '.join((name, tree, branch)).casefold()
        if not all(word in text for word in words) or (tree and not words):
            continue
        rank = 1.0 if ' '.join(words) == key else 0.94 if words and key.startswith(words[0]) else 0.82
        if tree:
            rank -= 0.24
        label = name if not tree else f'{name}  ·  {tree}'
        detail = '~/' + str(path.relative_to(HOME))
        if tree and branch and branch != tree:
            detail = f'{branch}  ·  {detail}'
        props = {'subtext': f'{app}  ·  {detail}', 'actions': options}
        hits.append((f'{tool}|{path}', label, icon, 100, rank, props))
    return sorted(hits, key=lambda m: (-m[4], m[1].casefold()))[:12]


def command(tool, folder):
    return {
        'repo': ['/usr/bin/code', str(folder)],
        'term': ['/usr/bin/ghostty', '+new-window', f'--working-directory={folder}'],
        'folder': ['/usr/bin/dolphin', str(folder)],
    }[tool]


class Projects(dbus.service.Object):
    def __init__(self, bus):
        super().__init__(bus, '/runner')
        self.token = ''
        self.cache = {}
        self.updated = 0
        self.last_use = monotonic()

    @dbus.service.method(API, in_signature='', out_signature='a(sss)')
    def Actions(self):
        return [(key, 'Open in ' + app, icon) for key, (app, icon) in TOOLS.items()]

    @dbus.service.method(API, in_signature='s', out_signature='a(sssida{sv})')
    def Match(self, query):
        if str(query).lower().split(' ', 1)[0] not in TOOLS:
            return []
        self.last_use = monotonic()
        if self.last_use - self.updated > 3:
            self.cache = inventory()
            self.updated = self.last_use
        return results(str(query), self.cache)

    @dbus.service.method(API, in_signature='s', out_signature='')
    def SetActivationToken(self, token):
        self.token = str(token)

    @dbus.service.method(API, in_signature='ss', out_signature='')
    def Run(self, match_id, action):
        default, _, raw = str(match_id).partition('|')
        tool = str(action) or default
        path = Path(raw)
        token, self.token = self.token, ''
        if default not in TOOLS or tool not in TOOLS or path not in inventory():
            return
        # Use an independent transient unit so apps survive the runner's idle timeout.
        args = ['/usr/bin/systemd-run', '--user', '--quiet', '--collect', '--no-block']
        env = os.environ.copy()
        if token:
            env['XDG_ACTIVATION_TOKEN'] = token
            args.append('--setenv=XDG_ACTIVATION_TOKEN')
        subprocess.run([*args, '--', *command(tool, path)], env=env, check=True, timeout=8)

    @dbus.service.method(API, in_signature='', out_signature='')
    def Teardown(self):
        self.token = ''


if __name__ == '__main__':
    DBusGMainLoop(set_as_default=True)
    loop = GLib.MainLoop()
    bus = dbus.SessionBus()
    runner = Projects(bus)
    name = dbus.service.BusName(SERVICE, bus=bus, do_not_queue=True)
    def idle():
        if monotonic() - runner.last_use > 90:
            loop.quit()
            return False
        return True
    GLib.timeout_add_seconds(30, idle)
    loop.run()
