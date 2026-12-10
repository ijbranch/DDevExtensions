"""Check that every IDE package symbol a DDevExtensions DLL imports is exported by the installed IDE.

Why: the Win32 DLL binds its coreide / delphicoreide imports statically ( `delayed` there breaks the
hooks, see CHANGELOG 3.16.4 ), and the compiler never checks an `external ... name` against the BPL.
If a RAD Studio update renames or removes one of those symbols, Windows refuses to load the whole DLL
into the 32-bit IDE.  Run this after every RAD Studio update, patch or repair, and after adding an
import.

  python -I Tools\\CheckIdeImports\\Check-IdeImports.py [dll ...]

With no arguments it checks both DLLs in Code\\DDevExtensions\\Bin.  Exit code 0 when every static
import resolves, 1 when one does not ( the DLL will not load ), 2 on a usage or file error.  A missing
DELAYED import ( Win64 ) is a warning only: that feature fails when it is first used.

Needs the pefile package ( pip install pefile ).
"""
import os
import sys

try:
    import pefile
except ImportError:
    print('Check-IdeImports: the pefile package is missing ( pip install pefile ).')
    sys.exit(2)

STUDIO = r'C:\Program Files (x86)\Embarcadero\Studio\37.0'
HERE = os.path.dirname(os.path.abspath(__file__))
BIN = os.path.normpath(os.path.join(HERE, '..', '..', 'Code', 'DDevExtensions', 'Bin'))
DEFAULT_DLLS = [os.path.join(BIN, 'DDevExtensionsD130.dll'), os.path.join(BIN, 'DDevExtensionsD130x64.dll')]

# pefile stops reading a module's exports after 8,192 names by default ( its max_symbol_exports
# argument ); rtl370.bpl and the IDE packages export far more, which would report most imports as
# missing.  The default is bound when pefile loads, so it must be passed to every PE().
MAX_EXPORTS = 1000000

_export_cache = {}


def bpl_folder(pe):
    """The IDE folder whose packages a DLL of this bitness loads."""
    is64 = pe.FILE_HEADER.Machine == pefile.MACHINE_TYPE['IMAGE_FILE_MACHINE_AMD64']
    return os.path.join(STUDIO, 'bin64' if is64 else 'bin')


def exports_of(path):
    """The set of names a module exports, cached."""
    if path not in _export_cache:
        pe = pefile.PE(path, fast_load=True, max_symbol_exports=MAX_EXPORTS)
        pe.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY['IMAGE_DIRECTORY_ENTRY_EXPORT']])
        names = set()
        if hasattr(pe, 'DIRECTORY_ENTRY_EXPORT'):
            for sym in pe.DIRECTORY_ENTRY_EXPORT.symbols:
                if sym.name:
                    names.add(sym.name.decode('latin-1'))
        _export_cache[path] = names
    return _export_cache[path]


def check(dll):
    """Return ( missing static, missing delayed, checked ) for one DLL."""
    pe = pefile.PE(dll)
    folder = bpl_folder(pe)
    missing_static, missing_delayed, checked = [], [], 0
    for attr, kind in (('DIRECTORY_ENTRY_IMPORT', 'static'), ('DIRECTORY_ENTRY_DELAY_IMPORT', 'delayed')):
        for entry in getattr(pe, attr, []):
            module = entry.dll.decode('latin-1')
            if not module.lower().endswith('.bpl'):
                continue  # Windows DLLs are not ours to check
            bpl = os.path.join(folder, module)
            if not os.path.isfile(bpl):
                target = missing_static if kind == 'static' else missing_delayed
                target.append('%s ( package not found in %s )' % (module, folder))
                continue
            exported = exports_of(bpl)
            for imp in entry.imports:
                if not imp.name:
                    continue  # by ordinal: nothing to compare
                name = imp.name.decode('latin-1')
                checked += 1
                if name not in exported:
                    (missing_static if kind == 'static' else missing_delayed).append('%s!%s' % (module, name))
    return missing_static, missing_delayed, checked


def main(argv):
    dlls = argv or DEFAULT_DLLS
    failed = False
    for dll in dlls:
        if not os.path.isfile(dll):
            print('Check-IdeImports: no such file: %s' % dll)
            return 2
        missing_static, missing_delayed, checked = check(dll)
        print('%s: %d package imports checked, %d static missing, %d delayed missing'
              % (os.path.basename(dll), checked, len(missing_static), len(missing_delayed)))
        for name in missing_static:
            print('  FAIL static  %s' % name)
        for name in missing_delayed:
            print('  WARN delayed %s' % name)
        failed = failed or bool(missing_static)
    print('RESULT: %s' % ('FAIL - a DLL above will not load into its IDE' if failed else 'PASS'))
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
