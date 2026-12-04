/**
 * A small, dependency-free XML parser, enough for the files Tiled writes (.tmx, .tsx): elements,
 * attributes, text and CDATA. The XML declaration, processing instructions, comments and the
 * DOCTYPE are skipped. Errors give the line number.
 */

export interface XmlElement {
  name: string;
  attrs: Record<string, string>;
  children: XmlElement[];
  /** The element's direct text (not its children's), entities decoded, CDATA included. */
  text: string;
}

const NAMED_ENTITIES: Record<string, string> = { lt: '<', gt: '>', amp: '&', quot: '"', apos: "'" };
const NAME = /[A-Za-z_:À-￿][-A-Za-z0-9_:.·À-￿]*/y;
const SPACE = /[ \t\n]*/y;

/** Sets an own, enumerable property, even one called "__proto__" (a plain assignment would set the prototype). */
function setOwn(obj: Record<string, string>, key: string, value: string): void {
  Object.defineProperty(obj, key, { value, enumerable: true, writable: true, configurable: true });
}

/** Parses an XML document and returns its root element. Throws on malformed input, with the line. */
export function parseXml(src: string): XmlElement {
  // XML end-of-line handling: every \r\n and lone \r reads as \n.
  const s = src.replace(/^﻿/, '').replace(/\r\n?/g, '\n');
  let pos = 0;
  let root: XmlElement | null = null;
  const stack: XmlElement[] = [];
  const opened: number[] = [];

  const lineAt = (at: number): number => {
    let line = 1;
    for (let i = 0; i < at && i < s.length; i++) if (s.charCodeAt(i) === 10) line++;
    return line;
  };
  const fail = (message: string, at: number = pos): never => {
    throw new Error(`XML line ${lineAt(at)}: ${message}`);
  };

  const skipSpace = (): boolean => {
    SPACE.lastIndex = pos;
    SPACE.exec(s);
    const moved = SPACE.lastIndex > pos;
    pos = SPACE.lastIndex;
    return moved;
  };
  const readName = (what: string): string => {
    NAME.lastIndex = pos;
    const m = NAME.exec(s);
    if (!m) return fail(`expected ${what}`);
    pos = NAME.lastIndex;
    return m[0];
  };

  /** Decodes the entity and character references of `raw`, which starts at `at` in the source. */
  const decode = (raw: string, at: number): string => {
    if (!raw.includes('&')) return raw;
    let out = '';
    let i = 0;
    for (;;) {
      const amp = raw.indexOf('&', i);
      if (amp < 0) return out + raw.slice(i);
      out += raw.slice(i, amp);
      const semi = raw.indexOf(';', amp);
      const body = semi < 0 ? '' : raw.slice(amp + 1, semi);
      if (semi < 0 || !/^(#x[0-9A-Fa-f]+|#[0-9]+|[A-Za-z][A-Za-z0-9]*)$/.test(body)) {
        return fail('a bare "&" (write &amp;) or an unterminated entity', at + amp);
      }
      if (body[0] === '#') {
        const code = body[1] === 'x' ? parseInt(body.slice(2), 16) : parseInt(body.slice(1), 10);
        if (!(code > 0 && code <= 0x10ffff) || (code >= 0xd800 && code <= 0xdfff)) {
          return fail(`invalid character reference &${body};`, at + amp);
        }
        out += String.fromCodePoint(code);
      } else {
        // Own keys only: "constructor" or "toString" are not entities.
        const named = Object.hasOwn(NAMED_ENTITIES, body) ? NAMED_ENTITIES[body] : undefined;
        if (named === undefined) return fail(`unknown entity &${body};`, at + amp);
        out += named;
      }
      i = semi + 1;
    }
  };

  const addText = (text: string, at: number): void => {
    const top = stack[stack.length - 1];
    if (top) {
      if (text.includes(']]>')) fail('"]]>" in text', at + text.indexOf(']]>'));
      top.text += decode(text, at);
    } else if (text.trim()) {
      fail(root ? 'text after the root element' : 'text before the root element', at + text.search(/\S/));
    }
  };

  const skipDoctype = (): void => {
    if (root || stack.length) fail('DOCTYPE inside the document');
    let depth = 0;
    let quote = '';
    for (let i = pos + 9; i < s.length; i++) {
      const c = s[i];
      if (quote) {
        if (c === quote) quote = '';
      } else if (s.startsWith('<!--', i)) {
        // Comments and processing instructions in the internal subset: their quotes, "]" and ">" do not count.
        const close = s.indexOf('-->', i + 4);
        if (close < 0) break;
        i = close + 2;
      } else if (s.startsWith('<?', i)) {
        const close = s.indexOf('?>', i + 2);
        if (close < 0) break;
        i = close + 1;
      } else if (c === '"' || c === "'") {
        quote = c;
      } else if (c === '[') {
        depth++;
      } else if (c === ']') {
        depth--;
      } else if (c === '>' && depth <= 0) {
        pos = i + 1;
        return;
      }
    }
    fail('unclosed DOCTYPE');
  };

  const openTag = (): void => {
    const start = pos;
    pos++;
    const name = readName('an element name after "<"');
    if (root && !stack.length) fail(`a second root element <${name}>`, start);
    const el: XmlElement = { name, attrs: {}, children: [], text: '' };
    for (;;) {
      const spaced = skipSpace();
      if (pos >= s.length) fail(`unclosed tag <${name}>`, start);
      if (s.startsWith('/>', pos)) {
        pos += 2;
        attach(el);
        return;
      }
      if (s[pos] === '>') {
        pos++;
        attach(el);
        stack.push(el);
        opened.push(start);
        return;
      }
      if (!spaced) fail(`expected a space, ">" or "/>" in <${name}>`);
      const attr = readName(`an attribute name in <${name}>`);
      skipSpace();
      if (s[pos] !== '=') fail(`expected "=" after the attribute ${attr} in <${name}>`);
      pos++;
      skipSpace();
      const quote = s[pos];
      if (quote !== '"' && quote !== "'") fail(`the value of ${attr} in <${name}> is not quoted`);
      const end = s.indexOf(quote, pos + 1);
      if (end < 0) fail(`unclosed value of ${attr} in <${name}>`);
      const raw = s.slice(pos + 1, end);
      if (raw.includes('<')) fail(`"<" in the value of ${attr} in <${name}>`, pos + 1 + raw.indexOf('<'));
      if (Object.prototype.hasOwnProperty.call(el.attrs, attr)) fail(`attribute ${attr} repeated in <${name}>`);
      // Attribute-value normalisation: literal tabs and newlines read as spaces (&#10; stays a newline).
      setOwn(el.attrs, attr, decode(raw.replace(/[\t\n]/g, ' '), pos + 1));
      pos = end + 1;
    }
  };

  const attach = (el: XmlElement): void => {
    const top = stack[stack.length - 1];
    if (top) top.children.push(el);
    else root = el;
  };

  const closeTag = (): void => {
    const start = pos;
    pos += 2;
    const name = readName('an element name after "</"');
    skipSpace();
    if (s[pos] !== '>') fail(`expected ">" to close </${name}>`);
    pos++;
    const top = stack[stack.length - 1];
    if (!top) return fail(`closing tag </${name}> without an open element`, start);
    if (top.name !== name) {
      return fail(`mismatched closing tag </${name}>: <${top.name}> (line ${lineAt(opened[opened.length - 1])}) is still open`, start);
    }
    stack.pop();
    opened.pop();
  };

  while (pos < s.length) {
    const lt = s.indexOf('<', pos);
    const end = lt < 0 ? s.length : lt;
    if (end > pos) addText(s.slice(pos, end), pos);
    if (lt < 0) break;
    pos = lt;
    if (s.startsWith('<!--', pos)) {
      const close = s.indexOf('-->', pos + 4);
      if (close < 0) fail('unclosed comment');
      pos = close + 3;
    } else if (s.startsWith('<![CDATA[', pos)) {
      const top = stack[stack.length - 1];
      if (!top) fail('CDATA outside the root element');
      const close = s.indexOf(']]>', pos + 9);
      if (close < 0) fail('unclosed CDATA section');
      if (top) top.text += s.slice(pos + 9, close);
      pos = close + 3;
    } else if (s.startsWith('<!DOCTYPE', pos)) {
      skipDoctype();
    } else if (s.startsWith('<?', pos)) {
      const close = s.indexOf('?>', pos + 2);
      if (close < 0) fail('unclosed processing instruction');
      pos = close + 2;
    } else if (s.startsWith('<!', pos)) {
      fail('unsupported markup declaration');
    } else if (s.startsWith('</', pos)) {
      closeTag();
    } else {
      openTag();
    }
  }
  if (stack.length) fail(`<${stack[stack.length - 1].name}> is never closed`, opened[opened.length - 1]);
  if (!root) return fail('no root element');
  return root;
}

/** The first child element called `name`, if any. */
export function xmlChild(el: XmlElement, name: string): XmlElement | undefined {
  return el.children.find((c) => c.name === name);
}

/** Every child element called `name`, in document order. */
export function xmlChildren(el: XmlElement, name: string): XmlElement[] {
  return el.children.filter((c) => c.name === name);
}
