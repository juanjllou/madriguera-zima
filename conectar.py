#!/usr/bin/env python3
"""Conecta (o desconecta) Madriguera con Claude Code.

  python3 conectar.py            agrega los avisos a ~/.claude/settings.json (o a $CLAUDE_CONFIG_DIR)
  python3 conectar.py --quitar   los quita y deja todo lo demás igual
  python3 conectar.py --ver      solo muestra qué cambiaría
  ... --archivo RUTA             otro settings.json

Solo agrega sus propios avisos; nunca toca los que ya tengas. Antes de escribir guarda una copia al lado."""
import json, os, shutil, sys, time

MARCA = 'Madriguera.app/Contents/MacOS/aviso'
PROGRAMA = '/Applications/' + MARCA
ORDEN = '[ -x "%s" ] && "%s" || true' % (PROGRAMA, PROGRAMA)       # sin la app instalada no hace nada
EVENTOS = ['SessionStart', 'UserPromptSubmit', 'PreToolUse', 'PostToolUse', 'PostToolUseFailure', 'PermissionRequest',
           'Notification', 'Stop', 'StopFailure', 'Interrupt', 'SessionEnd']


def quitar(c):
    h = c.get('hooks')
    for e in list(h or {}):
        grupos = []
        for g in h[e]:
            suyos = [x for x in g.get('hooks', []) if MARCA not in str(x.get('command', ''))]
            if suyos or not g.get('hooks'):
                grupos.append(dict(g, hooks=suyos) if 'hooks' in g else g)
        if grupos:
            h[e] = grupos
        else:
            del h[e]
    if h is not None and not h:
        del c['hooks']
    return c


def agregar(c):
    quitar(c)
    h = c.setdefault('hooks', {})
    for e in EVENTOS:
        h.setdefault(e, []).append({'hooks': [{'type': 'command', 'command': ORDEN, 'timeout': 5}]})
    return c


def main(a):
    f = a[a.index('--archivo') + 1] if '--archivo' in a else os.path.join(os.path.expanduser(os.environ.get('CLAUDE_CONFIG_DIR') or '~/.claude'), 'settings.json')
    f = os.path.realpath(f)
    antes = open(f, encoding='utf-8').read() if os.path.exists(f) else ''
    try:
        c = json.loads(antes) if antes.strip() else {}
    except ValueError:
        print('No toqué nada: %s no es un JSON válido.' % f); return 1
    despues = json.dumps((quitar if '--quitar' in a else agregar)(c), ensure_ascii=False, indent=2) + '\n'
    if '--ver' in a:
        print('%s: %s' % (f, 'sin cambios' if despues == antes else 'cambiaría solo la parte de avisos (hooks) de Madriguera')); return 0
    if json.loads(despues) == (json.loads(antes) if antes.strip() else None):
        print('Ya estaba así: %s' % f); return 0
    os.makedirs(os.path.dirname(f), exist_ok=True)
    if antes:
        shutil.copy2(f, f + '.antes-de-madriguera-' + time.strftime('%Y%m%d-%H%M%S'))
    t = f + '.madriguera-tmp'
    if os.path.exists(t):
        os.remove(t)
    with os.fdopen(os.open(t, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), 'w', encoding='utf-8') as s:      # nunca legible por otros
        s.write(despues)
    if antes:
        shutil.copymode(f, t)
    os.replace(t, f)
    print('%s: %s' % ('Desconectada' if '--quitar' in a else 'Conectada', f)); return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
