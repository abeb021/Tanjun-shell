#!/usr/bin/env bash
set -euo pipefail
expr="${1:-}"
[[ -n "$expr" ]] || exit 1
# Keep a single expression from becoming a memory/CPU bomb: cap length and
# reject huge integer exponents before either qalc or Python evaluates it.
[[ ${#expr} -le 256 ]] || exit 1
if [[ "$expr" =~ \*\*[[:space:]]*[0-9]{4,} ]]; then
  exit 1
fi
if command -v qalc >/dev/null 2>&1; then
  timeout 5 qalc -t -- "$expr"
  exit $?
fi
python3 - "$expr" <<'PY'
import ast
import sys

src = sys.argv[1]
tree = ast.parse(src, mode="eval")
ok = (
    ast.Expression,
    ast.BinOp,
    ast.UnaryOp,
    ast.Constant,
    ast.Add,
    ast.Sub,
    ast.Mult,
    ast.Div,
    ast.FloorDiv,
    ast.Mod,
    ast.Pow,
    ast.UAdd,
    ast.USub,
    ast.Load,
)
for node in ast.walk(tree):
    if not isinstance(node, ok):
        sys.exit(1)
    if isinstance(node, ast.BinOp) and isinstance(node.op, ast.Pow):
        exp = node.right
        if not isinstance(exp, ast.Constant) or not isinstance(exp.value, (int, float)):
            sys.exit(1)
        if abs(exp.value) > 1000:
            sys.exit(1)
sys.set_int_max_str_digits(1000)
result = eval(compile(tree, "<calc>", "eval"), {"__builtins__": {}}, {})
out = str(result)
if len(out) > 1000:
    sys.exit(1)
print(out)
PY
