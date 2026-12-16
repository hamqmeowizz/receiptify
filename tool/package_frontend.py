"""Create the clean source ZIP; never removes files from the working project.

Run after final QA: python tool/package_frontend.py --output <new-archive.zip>
Existing archives are refused. Python is a packaging convenience, not an app
dependency. Generated platform icons and the Gradle wrapper JAR are included.
"""
import argparse
import hashlib
import os
from pathlib import Path
import zipfile

ROOT = Path(__file__).resolve().parents[1]
SKIP_DIRS = {
    'build', '.dart_tool', '.gradle', '.kotlin', '.idea', '.git', '.vscode',
    'ephemeral', '.symlinks', 'Pods', '.cxx', '__pycache__', '.pub-cache',
    '.pub', 'coverage', '.swiftpm', '.build', '.widget_preview', 'xcuserdata', '.vs',
}
SKIP_NAMES = {
    'local.properties', '.flutter-plugins-dependencies', '.flutter-plugins',
    'Generated.xcconfig', 'flutter_export_environment.sh', '.last_build_id',
    '.DS_Store', 'key.properties',
}


def included(path):
    relative = path.relative_to(ROOT)
    if any(part in SKIP_DIRS for part in relative.parts):
        return False
    if path.name in SKIP_NAMES or path.name.startswith('.env'):
        return False
    if path.suffix.lower() in {'.iml', '.ipr', '.iws', '.pyc', '.log', '.jks', '.keystore', '.p12', '.mobileprovision'}:
        return False
    if relative.parts[:2] == ('docs', 'recordings') and path.name != 'Receiptify_Demo.mp4':
        return False
    return not (relative.parts[:2] == ('android', 'app') and len(relative.parts) > 2 and relative.parts[2] in {'debug', 'profile', 'release'})


def package(output):
    duplicates = set()
    for stem in ('confused', 'offline'):
        canonical = ROOT / f'assets/images/mascot_{stem}.png'
        original = ROOT / f'assets/images/moscot_{stem}.png'
        if original.exists():
            if original.read_bytes() != canonical.read_bytes():
                raise RuntimeError(f'Duplicate differs; refusing to exclude {original.name}')
            duplicates.add(original)
            print(f'Verified duplicate {original.name}: {hashlib.sha256(original.read_bytes()).hexdigest()}')
    if output.exists():
        raise FileExistsError(f'Refusing to overwrite {output}')
    output.parent.mkdir(parents=True, exist_ok=True)
    count = 0
    with zipfile.ZipFile(output, 'x', compression=zipfile.ZIP_DEFLATED, compresslevel=6) as archive:
        for directory, folders, files in os.walk(ROOT, followlinks=False):
            folders[:] = sorted(name for name in folders if name not in SKIP_DIRS and not (Path(directory) / name).is_symlink() and not (Path(directory) / name).is_junction())
            for name in sorted(files):
                path = Path(directory) / name
                if path.is_symlink() or path in duplicates or not included(path):
                    continue
                relative = path.relative_to(ROOT).as_posix()
                # Store the small final report verbatim: its fixed-width ZIP
                # byte-count can be updated without changing archive length.
                compression = zipfile.ZIP_STORED if relative == 'docs/phase-10.md' else zipfile.ZIP_DEFLATED
                archive.write(path, 'receiptify/' + relative, compress_type=compression)
                count += 1
    with zipfile.ZipFile(output) as archive:
        if archive.testzip() is not None:
            raise RuntimeError('ZIP CRC verification failed')
        for essential in ['pubspec.lock', 'android/gradle/wrapper/gradle-wrapper.jar', 'lib/main.dart', 'test/fixtures/receipt_assignment.png']:
            archive.getinfo('receiptify/' + essential)
    print(f'{count} files, {output.stat().st_size} bytes: {output}')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path, required=True)
    package(parser.parse_args().output.resolve())
