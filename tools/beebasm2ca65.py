#!/usr/bin/env python3
r"""
Mechanical beebasm -> ca65 syntax converter for the Crazee Rider BBC source.

This does NOT change any logic. It only rewrites beebasm-specific syntax
into ca65 equivalents so the original 6502 instruction stream can be fed
to cl65/ca65 unchanged:

  - comments:       \\ or \  (to end of line)      -> ;
  - labels:         .name                          -> name:
  - hex literals:   &FF                             -> $FF
  - low/high byte:  X MOD 256 / X DIV 256           -> <X / >X
  - int division:   INT(a/b)                        -> computed constant
  - data:           EQUB/EQUW/EQUD                  -> .byte/.word/.dword
  - strings:        EQUS "text"                     -> .byte <mapped bytes>
                     (applying any active MAPCHAR remap, computed here so
                     the output never needs ca65 .charmap state)
  - storage:        SKIP n                          -> .res n
  - placement:      ORG addr                        -> .org addr
  - binary include:  INCBIN "path"                  -> .incbin "path"
  - statement separator ':'  -> split into separate lines (ca65 has no
    inline statement separator for mnemonics)

Operators AND/OR/EOR/DIV/MOD appearing as part of a data/constant
expression (not as the first token of a statement, where they are real
6502 mnemonics) are rewritten to ca65's &, |, ^, /, .MOD.

Anything this script can't confidently classify is left untouched and
flagged with a "; BEEBASM2CA65 REVIEW:" comment so it's easy to grep for.
"""
import re
import sys

DIRECTIVE_MAP = {
    "EQUB": ".byte",
    "EQUW": ".word",
    "EQUD": ".dword",
    "SKIP": ".res",
    "ORG":  ".org",
    "INCBIN": ".incbin",
}

HEX_RE = re.compile(r'&([0-9A-Fa-f]+)\b')
INT_DIV_RE = re.compile(r'INT\(\s*(\d+)\s*/\s*(\d+)\s*\)')
LABEL_RE = re.compile(r'^\.([A-Za-z_][A-Za-z0-9_]*)\s*(.*)$')
WORD_RE = re.compile(r'[A-Za-z_][A-Za-z0-9_]*')


def split_code_and_comment(line):
    """Find the first beebasm comment-start ('\\') outside a "..." string."""
    in_string = False
    for i, ch in enumerate(line):
        if ch == '"':
            in_string = not in_string
        elif ch == '\\' and not in_string:
            return line[:i], line[i:]
    return line, ''


def split_statements(code):
    """Split on ':' outside "..." strings."""
    parts = []
    cur = []
    in_string = False
    for ch in code:
        if ch == '"':
            in_string = not in_string
            cur.append(ch)
        elif ch == ':' and not in_string:
            parts.append(''.join(cur))
            cur = []
        else:
            cur.append(ch)
    parts.append(''.join(cur))
    return [p.strip() for p in parts if p.strip() != '']


def convert_hex(text):
    return HEX_RE.sub(lambda m: '$' + m.group(1), text)


def convert_int_div(text):
    return INT_DIV_RE.sub(lambda m: str(int(m.group(1)) // int(m.group(2))), text)


def convert_mod_div_256(text):
    # "X MOD 256" -> "<X" ; "X DIV 256" -> ">X" (ca65 unary low/high-byte).
    # If X is itself an immediate operand ("#SYM"), the '#' addressing-mode
    # marker must stay outermost: "#SYM MOD 256" -> "#<SYM", not "<#SYM".
    def repl(prefix):
        def _r(m):
            token = m.group(1)
            if token.startswith('#'):
                return '#' + prefix + token[1:]
            return prefix + token
        return _r
    text = re.sub(r'(\S+)\s+MOD\s+256\b', repl('<'), text)
    text = re.sub(r'(\S+)\s+DIV\s+256\b', repl('>'), text)
    return text


OPERATOR_REPLACEMENTS = {
    "AND": "&",
    "OR": "|",
    "EOR": "^",
    "DIV": "/",
    "MOD": ".mod",
}


def convert_operators(text):
    """Rewrite AND/OR/EOR/DIV/MOD used as binary operators into ca65
    operator syntax. Callers always pass text with any leading
    mnemonic/directive name already stripped off, so every word token
    found here is part of a data/constant expression, never an opcode -
    all occurrences are eligible for rewriting, regardless of position."""
    tokens = list(WORD_RE.finditer(text))
    if not tokens:
        return text
    out = []
    last_end = 0
    for m in tokens:
        upper = m.group(0).upper()
        replacement = OPERATOR_REPLACEMENTS.get(upper)
        if replacement is not None:
            out.append(text[last_end:m.start()])
            out.append(replacement)
            last_end = m.end()
    out.append(text[last_end:])
    return ''.join(out)


class MapcharState:
    def __init__(self):
        self.first = ord(' ')
        self.new = ord(' ')  # identity by default

    def set_range(self, first_char, new_code):
        self.first = ord(first_char)
        self.new = new_code

    def encode(self, s):
        out = []
        for c in s:
            code = ord(c)
            out.append((code - self.first + self.new) & 0xFF)
        return out


MAPCHAR_RE = re.compile(r"^MAPCHAR\s+'(.)'\s*,\s*'(.)'\s*,\s*(\d+)\s*$")
EQUS_RE = re.compile(r'^EQUS\s*"(.*)"\s*$')


def convert_statement(stmt, mapchar):
    m = MAPCHAR_RE.match(stmt)
    if m:
        first_char, _last_char, new_code = m.groups()
        mapchar.set_range(first_char, int(new_code))
        return None  # consumed, nothing to emit

    label_m = LABEL_RE.match(stmt)
    label = None
    rest = stmt
    if label_m:
        label = label_m.group(1)
        rest = label_m.group(2).strip()

    if rest == '':
        return (f"{label}:" if label else None)

    # EQUS needs the raw string before any hex/operator rewriting touches it
    equs_m = EQUS_RE.match(rest)
    if equs_m:
        raw = equs_m.group(1)
        bytes_ = mapchar.encode(raw)
        byte_list = ','.join(f'${b:02X}' for b in bytes_)
        line = f".byte {byte_list}"
        if label:
            return f"{label}:\n{line}"
        return line

    # Identifier-based tokenizing (not just whitespace-split) so glued
    # forms like "EQUB&0" (no space before the operand) still split into
    # directive "EQUB" + operand "&0" correctly.
    tok_m = re.match(r'^([A-Za-z_][A-Za-z0-9_]*)\s*(.*)$', rest)
    first_tok = tok_m.group(1) if tok_m else ''
    first_upper = first_tok.upper()

    rest_conv = convert_int_div(rest)
    rest_conv = convert_hex(rest_conv)
    rest_conv = convert_mod_div_256(rest_conv)

    if first_upper in DIRECTIVE_MAP:
        directive = DIRECTIVE_MAP[first_upper]
        remainder = rest_conv[len(first_tok):].strip()
        # directive name itself shouldn't be re-scanned for operators
        body = convert_operators(remainder)
        # ca65's .byte rejects any expression that evaluates negative
        # outright ("Range error... not in [0..255]") rather than
        # wrapping it to two's complement - this bites both plain
        # negative literals (EQUB -8) and label-difference expressions
        # used as self-modifying relative-branch-offset tables
        # (EQUB label1-label2-2, where label1 precedes label2). Wrapping
        # the whole expression in the unary low-byte operator fixes both:
        # <(anything) is always in [0,255] by definition, and for an
        # already-nonnegative byte value it's a no-op.
        if directive == ".byte" and body:
            body = f"<({body})"
        elif directive == ".word" and body:
            body = f"({body}) & $FFFF"
        elif directive == ".dword" and body:
            body = f"({body}) & $FFFFFFFF"
        rest_conv = f"{directive} {body}" if body else directive
    else:
        # real 6502 instruction (or raw constant-assignment line like
        # "road_height=80") - first token is the mnemonic/identifier,
        # don't touch it; convert operators only in what follows.
        body = rest_conv[len(first_tok):]
        body = convert_operators(body)
        rest_conv = first_tok + body

    if label:
        return f"{label}:\n{rest_conv}"
    return rest_conv


def convert_file(src_path, dst_path):
    mapchar = MapcharState()
    out_lines = []
    with open(src_path, 'r', encoding='ascii', errors='replace') as f:
        for raw_line in f:
            raw_line = raw_line.rstrip('\n').rstrip('\r')
            code, comment = split_code_and_comment(raw_line)
            comment_out = (';' + comment[1:]) if comment else ''
            statements = split_statements(code)

            if not statements:
                if comment_out:
                    out_lines.append(comment_out)
                else:
                    out_lines.append('')
                continue

            emitted = []
            for stmt in statements:
                try:
                    result = convert_statement(stmt, mapchar)
                except Exception as e:
                    result = f"; BEEBASM2CA65 REVIEW (error: {e}): {stmt}"
                if result is not None:
                    emitted.append(result)

            if not emitted:
                if comment_out:
                    out_lines.append(comment_out)
                continue

            text = '\n'.join(emitted)
            if comment_out:
                text += '  ' + comment_out
            out_lines.append(text)

    with open(dst_path, 'w') as f:
        f.write('\n'.join(out_lines) + '\n')


def main():
    if len(sys.argv) < 3:
        print("usage: beebasm2ca65.py <src.6502> <dst.asm> [more pairs...]")
        sys.exit(1)
    args = sys.argv[1:]
    for i in range(0, len(args), 2):
        src, dst = args[i], args[i + 1]
        convert_file(src, dst)
        print(f"{src} -> {dst}")


if __name__ == '__main__':
    main()
