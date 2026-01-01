from pathlib import Path
import re
p = Path(r"c:\Users\Administrator\Desktop\MY APPS\Soul-support-hariprasad\apps\app_user\lib\l10n\app_localizations.dart")
s = p.read_text(encoding='utf-8')
start_marker = "'en': {"
start_idx = s.find(start_marker)
if start_idx == -1:
    print('start marker not found')
    raise SystemExit(1)
else:
    open_brace_idx = s.find('{', start_idx)
    i = open_brace_idx
    depth = 0
    end_idx = -1
    while i < len(s):
        if s[i] == '{':
            depth += 1
        elif s[i] == '}':
            depth -= 1
            if depth == 0:
                end_idx = i
                break
        i += 1
    if end_idx == -1:
        print('could not find end of en map')
        raise SystemExit(1)
    else:
        en_content = s[open_brace_idx+1:end_idx]
        lines = en_content.splitlines()
        seen = set()
        new_lines = []
        # match simple key: 'value', pairs
        key_re = re.compile(r"\s*'([^']+)'\s*:\s*(?:'.*?'|\".*?\")\s*,?\s*(//.*)?$")
        removed = 0
        for line in lines:
            m = key_re.match(line)
            if m:
                key = m.group(1)
                if key in seen:
                    removed += 1
                    continue
                seen.add(key)
                new_lines.append(line)
            else:
                new_lines.append(line)
        new_en = '\n'.join(new_lines)
        new_s = s[:open_brace_idx+1] + new_en + s[end_idx:]
        backup = p.with_suffix('.dart.bak')
        backup.write_text(s, encoding='utf-8')
        p.write_text(new_s, encoding='utf-8')
        print(f'deduped en map: removed {removed} duplicate key lines')
