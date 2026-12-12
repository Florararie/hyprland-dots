.pragma library

// Small arithmetic evaluator for the launcher. This is a hand-written
// recursive-descent parser, not eval(), so a search query can never run code.
//
//   expr    := term (("+" | "-") term)*
//   term    := unary (("*" | "/" | "%") unary)*
//   unary   := ("-" | "+") unary | power
//   power   := primary ("^" unary)?
//   primary := number | constant | function "(" expr ("," expr)* ")" | "(" expr ")"

var constants = {
    "pi": Math.PI,
    "e": Math.E,
    "tau": Math.PI * 2
};

var functions1 = {
    "sqrt": Math.sqrt,
    "cbrt": Math.cbrt,
    "abs": Math.abs,
    "sin": Math.sin,
    "cos": Math.cos,
    "tan": Math.tan,
    "asin": Math.asin,
    "acos": Math.acos,
    "atan": Math.atan,
    "log": function (x) { return Math.log10(x); },
    "ln": Math.log,
    "exp": Math.exp,
    "floor": Math.floor,
    "ceil": Math.ceil,
    "round": Math.round
};

// Characters that make an expression worth evaluating. Plain words are left
// to application search; "12" alone still counts so the launcher can echo the
// value and let Enter copy it.
function looksLikeExpression(text) {
    var value = String(text).trim();
    if (value.charAt(0) === "=")
        value = value.substring(1);
    if (!/[0-9()]/.test(value))
        return false;
    return /^[0-9.+\-*/%^(),\s a-zA-Z]+$/.test(value);
}

function tokenize(text) {
    var tokens = [];
    var i = 0;
    while (i < text.length) {
        var ch = text.charAt(i);
        if (ch === " " || ch === "\t") {
            i++;
            continue;
        }
        if (/[0-9.]/.test(ch)) {
            var start = i;
            while (i < text.length && /[0-9.]/.test(text.charAt(i)))
                i++;
            var literal = text.substring(start, i);
            if ((literal.match(/\./g) || []).length > 1)
                throw new Error("bad number");
            tokens.push({ "type": "number", "value": parseFloat(literal) });
            continue;
        }
        if (/[a-zA-Z_]/.test(ch)) {
            var nameStart = i;
            while (i < text.length && /[a-zA-Z0-9_]/.test(text.charAt(i)))
                i++;
            tokens.push({ "type": "name", "value": text.substring(nameStart, i).toLowerCase() });
            continue;
        }
        if ("+-*/%^(),".indexOf(ch) >= 0) {
            tokens.push({ "type": "op", "value": ch });
            i++;
            continue;
        }
        throw new Error("unexpected character");
    }
    return tokens;
}

function Parser(tokens) {
    this.tokens = tokens;
    this.index = 0;
}

Parser.prototype.peek = function () {
    return this.index < this.tokens.length ? this.tokens[this.index] : null;
};

Parser.prototype.take = function () {
    var token = this.peek();
    this.index++;
    return token;
};

Parser.prototype.match = function (value) {
    var token = this.peek();
    if (token && token.type === "op" && token.value === value) {
        this.index++;
        return true;
    }
    return false;
};

Parser.prototype.expect = function (value) {
    if (!this.match(value))
        throw new Error("expected " + value);
};

Parser.prototype.expression = function () {
    var value = this.term();
    while (true) {
        if (this.match("+"))
            value += this.term();
        else if (this.match("-"))
            value -= this.term();
        else
            return value;
    }
};

Parser.prototype.term = function () {
    var value = this.unary();
    while (true) {
        if (this.match("*"))
            value *= this.unary();
        else if (this.match("/"))
            value /= this.unary();
        else if (this.match("%"))
            value %= this.unary();
        else
            return value;
    }
};

Parser.prototype.unary = function () {
    if (this.match("-"))
        return -this.unary();
    if (this.match("+"))
        return this.unary();
    return this.power();
};

Parser.prototype.power = function () {
    var value = this.primary();
    if (this.match("^"))
        value = Math.pow(value, this.unary());
    return value;
};

Parser.prototype.primary = function () {
    var token = this.take();
    if (!token)
        throw new Error("unexpected end");

    if (token.type === "number")
        return token.value;

    if (token.type === "name") {
        if (this.match("(")) {
            var args = [];
            if (!this.match(")")) {
                do {
                    args.push(this.expression());
                } while (this.match(","));
                this.expect(")");
            }
            var fn = functions1[token.value];
            if (token.value === "min" || token.value === "max") {
                if (args.length === 0)
                    throw new Error("missing argument");
                return token.value === "min"
                        ? Math.min.apply(null, args)
                        : Math.max.apply(null, args);
            }
            if (token.value === "pow") {
                if (args.length !== 2)
                    throw new Error("pow takes two arguments");
                return Math.pow(args[0], args[1]);
            }
            if (!fn)
                throw new Error("unknown function");
            if (args.length !== 1)
                throw new Error("wrong argument count");
            return fn(args[0]);
        }
        if (token.value in constants)
            return constants[token.value];
        throw new Error("unknown name");
    }

    if (token.type === "op" && token.value === "(") {
        var value = this.expression();
        this.expect(")");
        return value;
    }

    throw new Error("unexpected token");
};

function format(value) {
    if (typeof value !== "number" || !isFinite(value))
        return "";
    // 12 significant digits removes float noise like 0.30000000000000004
    // without mangling large results.
    var rounded = Number(value.toPrecision(12));
    if (Object.is(rounded, -0))
        rounded = 0;
    var text = String(rounded);
    if (text.indexOf("e") >= 0)
        return text;
    return text;
}

// Returns { ok, value, display } where value is the number and display is the
// string shown in the launcher.
function evaluate(text) {
    var source = String(text).trim();
    if (source.charAt(0) === "=")
        source = source.substring(1).trim();
    if (source === "")
        return { "ok": false, "value": 0, "display": "" };

    try {
        var parser = new Parser(tokenize(source));
        var value = parser.expression();
        if (parser.index < parser.tokens.length)
            throw new Error("trailing input");
        var display = format(value);
        if (display === "")
            throw new Error("not finite");
        return { "ok": true, "value": value, "display": display };
    } catch (error) {
        return { "ok": false, "value": 0, "display": "" };
    }
}
