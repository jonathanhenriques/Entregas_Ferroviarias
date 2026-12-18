"""Format the active source without changing the preserved prototype."""
from pathlib import Path
import sys

root = Path(__file__).resolve().parents[1]
local_tools = root / 'build' / 'dev_tools'
if local_tools.is_dir():
    sys.path.insert(0, str(local_tools))

try:
    from gdtoolkit.formatter.__main__ import main
except ImportError:
    raise SystemExit('Instale: python -m pip install -r tools/requirements-dev.txt')

arguments = sys.argv[1:]
failed = False
for directory in ['game', 'tests']:
    for path in (root / directory).rglob('*.gd'):
        sys.argv = ['gdformat', '--line-length', '100', *arguments, str(path)]
        try:
            main()
        except SystemExit as error:
            if error.code:
                failed = True
        except AssertionError:
            raise SystemExit('O formatador não entendeu a sintaxe em ' + str(path))
raise SystemExit(1 if failed else 0)
