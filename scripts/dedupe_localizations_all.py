from pathlib import Path
import re

p = Path(r"c:\Users\Administrator\Desktop\MY APPS\Soul-support-hariprasad\apps\app_user\lib\l10n\app_localizations.dart")
s = p.read_text(encoding='utf-8')

# Find all language maps like 'en': { ... }
map_start_re = re.compile(r"('([a-z]{2})'\s*:\s*\{)", re.IGNORECASE)

offset = 0
removed_total = 0
new_s = s

for m in map_start_re.finditer(s):
    start_marker = m.group(1)
    lang = m.group(2)
    start_idx = m.start(1)
    # find the opening brace position
    open_brace_idx = new_s.find('{', start_idx)
    if open_brace_idx == -1:
        continue
    i = open_brace_idx
    depth = 0
    end_idx = -1
    while i < len(new_s):
        if new_s[i] == '{':
            depth += 1
        elif new_s[i] == '}':
            depth -= 1
            if depth == 0:
                end_idx = i
                break
        i += 1
    if end_idx == -1:
        print(f'Could not find end of map for {lang}, skipping')
        continue
    content = new_s[open_brace_idx+1:end_idx]
    lines = content.splitlines()
    seen = set()
    new_lines = []
    key_re = re.compile(r"\s*'([^']+)'\s*:\s*(?:'.*?'|\".*?\")\s*,?\s*(//.*)?$")
    removed = 0
    for line in lines:
        mm = key_re.match(line)
        if mm:
            key = mm.group(1)
            if key in seen:
                removed += 1
                continue
            seen.add(key)
            new_lines.append(line)
        else:
            new_lines.append(line)
    if removed > 0:
        new_content = '\n'.join(new_lines)
        new_s = new_s[:open_brace_idx+1] + new_content + new_s[end_idx:]
        removed_total += removed
        print(f'Removed {removed} duplicate key lines from {lang} map')

if removed_total > 0:
    backup = p.with_suffix('.dart.bak')
    backup.write_text(s, encoding='utf-8')
    p.write_text(new_s, encoding='utf-8')
    print(f'Total duplicates removed: {removed_total}')
else:
    print('No duplicates found')
