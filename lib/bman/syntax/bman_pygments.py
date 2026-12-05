import json
import sys

from pygments import lex
from pygments.lexers import get_lexer_by_name
from pygments.util import ClassNotFound


def tokens(language, source):
    try:
        lexer = get_lexer_by_name(language, stripnl=False, ensurenl=False, startinline=True)
    except ClassNotFound:
        return None

    return [[str(kind), text] for kind, text in lex(source, lexer)]


requests = json.load(sys.stdin.buffer)
json.dump([tokens(language, source) for language, source in requests], sys.stdout)
