import { readFileSync } from 'node:fs';
import { deflateSync, inflateSync } from 'node:zlib';
import { describe, expect, it } from 'vitest';
import { blank, blit, crop, decodePng, encodePng, imageHash, sameImage } from '../scripts/tiled/png';
import type { Rgba } from '../scripts/tiled/png';
import { decodePng as decodeDelivered } from './pngPixels';

/*
 * PNGs written byte by byte by a small Python writer (every row filter in turn, IDAT split in
 * several chunks, ancillary tEXt / tIME / private chunks in some), and the RGBA Pillow 13 gives
 * for each (`Image.open(...).convert('RGBA')`). The 16-bit grey case is the one exception: Pillow
 * clips I;16 to 255 where this decoder keeps the high byte (as Pillow itself does for 16-bit RGB,
 * grey+alpha and RGBA), so its colours are the samples' high bytes; its alpha is Pillow's.
 */
const PILLOW_CASES: { name: string; width: number; height: number; png: string; rgba: string }[] = [
  { name: 'grey 1-bit, ancillary chunks', width: 5, height: 3,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAADAQAAAABzTfhVAAAAD3RFWHRDb21tZW50AGZpeHR1cmWXD8ZYAAAAAnByVnQBAnN531IAAAAOSURBVHjaY9BgfMB0AQAERgHclpQRMQAAAAd0SU1FB+oMBAwAADiDEXYAAAAASUVORK5CYII=',
    rgba: 'AAAA/wAAAP//////AAAA//////////////////////8AAAD/AAAA//////8AAAD///////////8AAAD/' },
  { name: 'grey 2-bit', width: 5, height: 3,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAADAgAAAAA07YKFAAAAEUlEQVR42mNgcmBcMocp3AEACHcCHSbJLh4AAAAASUVORK5CYII=',
    rgba: 'AAAA/wAAAP8AAAD/qqqq/1VVVf+qqqr/qqqq/1VVVf8AAAD/VVVV////////////qqqq//////+qqqr/' },
  { name: 'grey 4-bit', width: 5, height: 3,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAADBAAAAAC7rXclAAAAFElEQVR42mMo2a/AyF9xk+mDrQAAGH4D9L8WRo8AAAAASUVORK5CYII=',
    rgba: 'd3d3/0RERP+7u7v//////yIiIv8AAAD//////4iIiP93d3f/ZmZm////////////zMzM/0RERP93d3f/' },
  { name: 'grey 8-bit', width: 5, height: 3,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAADCAAAAAB+XZokAAAAG0lEQVR42mOomG1y6iuj//0vLw4zuX7wX3cAAFXBCckumxmhAAAAAElFTkSuQmCC',
    rgba: 'eHh4/5ubm/80NDT/ysrK//X19f9PT0//Li4u/yIiIv8KCgr/zc3N/5SUlP8eHh7/cXFx/7i4uP+NjY3/' },
  { name: 'grey 8-bit + tRNS', width: 5, height: 3,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAADCAAAAAB+XZokAAAAAnRSTlMAQABPjKgAAAAbSURBVHjaY3Bo2u7Ax/hu4sFbZkzeB+uufQAAQwEIa8gNvTAAAAAASUVORK5CYII=',
    rgba: 'QEBAAIKCgv+3t7f/QEBAAA4ODv/u7u7/f39//0BAQAAaGhr/UFBQ/zk5Of9AQEAAvr6+//Dw8P9AQEAA' },
  { name: 'grey 16-bit', width: 5, height: 3,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAADEAAAAAAuzUZnAAAAKklEQVR42mPQdPgR1vpZ6BaDNaNX5zKb855PKjLWMzmKcbUsSzAoUmUHAN0BDFOb3tFvAAAAAElFTkSuQmCC',
    rgba: 'KSkp//j4+P+FhYX/EhIS/wAAAP9KSkr/8PDw/7+/v/+jo6P/CwsL/4uLi//6+vr/ZWVl/9PT0/8wMDD/' },
  { name: 'rgb 8-bit, 4 IDAT chunks', width: 5, height: 3,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAADCAIAAADUVFKvAAAAEElEQVR42mNY6ntKQtVgt2yusM69sjiLWAAAABBJREFUa8rVjHo35QRnMvYsD/LRVgX4nuoAAAAQSURBVN7PuoIpv1lM0UcolPXH82nKzlACAAAACUlEQVQ8EvNrAZgIEPTbm/4JAAAAAElFTkSuQmCC',
    rgba: 'pU3K/xglMP+7HW3/Eyze/9Yje/8u2R7/P3If/8sZcf8XRJT/1kk8/51cNP9gvjH/IB5p//7aoP/u6Ln/' },
  { name: 'rgb 8-bit + tRNS', width: 5, height: 3,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAADCAIAAADUVFKvAAAABnRSTlMACgAUAB7FNin/AAAAN0lEQVR42mPgEpEr2XvAIUkMyNB2q2PMPsvfoHNTXtps70sXdoNpTDy2lUDOsXtLitvP2zxXAwBgHRCTxoKgvgAAAABJRU5ErkJggg==',
    rgba: 'ChQeAHS9wP9AYhb/ChQeACtGfv9rzQ//6/no/woUHgDH/WL/zi34/3cKiP8KFB4A0PLC/zqEMf8KFB4A' },
  { name: 'rgb 16-bit', width: 5, height: 3,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAADEAIAAACExI7sAAAAaElEQVR42gFdAKL/AO0PvyKIxUbuX04DS6057WwpYKsFFPDCDla952/YXQFQdlY8edzK0uKSyvEGJIyh8UF1qaSBPslC28T4FroCGwB1yxYblKbeTyNV4kYOGOj/LN+T0dVmNRVNTVHkHSEsnnVdDykAAAAASUVORK5CYII=',
    rgba: '7b+I/0ZfA/+t7Sn/qxTC/1bn2P9QVnn/GjhD/yDENP+VaHL/1yyI/2vLj/+uFmb/AtIc/8H7R/8Medn/' },
  { name: 'palette 1-bit', width: 5, height: 3,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAADAQMAAABh+Fe7AAAABlBMVEVK6+hZybNsVpTSAAAADklEQVR42mNIYHzA9AIABXYCLPGFulYAAAAASUVORK5CYII=',
    rgba: 'Suvo/1nJs/9ZybP/Suvo/0rr6P9ZybP/Wcmz/1nJs/9K6+j/Suvo/1nJs/9ZybP/Suvo/0rr6P9ZybP/' },
  { name: 'palette 2-bit', width: 5, height: 3,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAADAgMAAAAmWC1rAAAADFBMVEVjt+8YbXGT+Gyo4CTrxRYhAAAAEUlEQVR42mP468B4eS1TgQMAEbADcex+9i0AAAAASUVORK5CYII=',
    rgba: 'qOAk/6jgJP+o4CT/GG1x/xhtcf+o4CT/GG1x/2O37/+o4CT/k/hs/xhtcf9jt+//Y7fv/6jgJP+o4CT/' },
  { name: 'palette 4-bit + tRNS', width: 5, height: 3,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAADBAMAAACpGNjLAAAAJFBMVEVLt1ZdxJXbFl7B4nRBKxte4nFK+9L1I34vqsFj2tzLRFW6aiTsKlyXAAAABHRSTlMAgP8HX+YVywAAABRJREFUeNpjKFmxgDGI7wOTknsCABneA9mA+o/pAAAAAElFTkSuQmCC',
    rgba: '9SN+/0ErG//LRFX/L6rB/8tEVf9e4nH/2xZe/0r70v9Lt1YAXuJx//Ujfv9BKxv/y0RV//Ujfv+6aiT/' },
  { name: 'palette 8-bit + tRNS, 3 IDAT chunks, ancillary chunks', width: 5, height: 3,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAADCAMAAABs6DXKAAAAD3RFWHRDb21tZW50AGZpeHR1cmWXD8ZYAAAAAnByVnQBAnN531IAAAA8UExUReluJz7D7K08+ipDcQwWczZBll3R1HR/LLxnb/OAkG7rYpcV9kpD14Ez9rIxLpz4PzDElQr0ycPjhiFa427tLPEAAAAKdFJOUwAZMktkfZavyOH+Idt+AAAACklEQVR42mPg4GRlZ2FkFB0/ygAAAApJREFU//f/Hz/Tf5Y/3KLMPE4AAAAGSURBVJ8BJrQGM08i9FgAAAAHdElNRQfqDAQMAAA4gxF2AAAAAElFTkSuQmCC',
    rgba: 'vGdvyPOAkOE2QZZ9dH8srwwWc2R0fyyvNkGWfQwWc2StPPoyCvTJ/13R1JbzgJDh6W4nAIEz9v8MFnNk' },
  { name: 'grey+alpha 8-bit', width: 5, height: 3,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAADCAQAAADxPw1zAAAAKklEQVR42mMwq+tqmqr6bPa704wnbfaaSbs+YTw+i+mwRP3GuV87ixzEAAInD0Qj4Bh7AAAAAElFTkSuQmCC',
    rgba: 'NjY2foqKioKVlZUl5ubmm+7u7svJyck8hoaGcqGhobeFhYW4TExMUoyMjFQFBQUjPj4+rA4ODiqMjIxo' },
  { name: 'grey+alpha 16-bit', width: 5, height: 3,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAADEAQAAAChr9EwAAAASklEQVR42gE/AMD/AGr/BfcShVDnelcIpBwiS2S8DXq7ATv4rRizygkLoeYStfcp6HXvO7lbAnrg81qEnuZZSJ+uoGNrJqyFo7/FjhIeuj2vk9UAAAAASUVORK5CYII=',
    rgba: 'ampqBRISElB6enoIHBwcS7y8vHo7Ozut7u7uto+Pj8iGhoawdXV1abW1taBycnKc19fXdunp6db6+voo' },
  { name: 'rgba 8-bit', width: 5, height: 3,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAADCAYAAABbNsX4AAAASklEQVR42gE/AMD/ALnw9pHVdOQC0YR5cQWXmqtIngtwAYEKTg5s30lksdDtZY75eQEs5Bm4Aqn5cWoNZgcpBDJkSihECQujcd2uvogbm4cPXf0AAAAASUVORK5CYII=',
    rgba: 'ufD2kdV05ALRhHlxBZeaq0ieC3CBCk4O7emXcp65hNcssv3YWJYWkCoDv3j6T56bouvoIVT2BuP7B/M+' },
  { name: 'rgba 16-bit', width: 5, height: 3,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAADEAYAAAALphm7AAAAhklEQVR42gF7AIT/ANQNm1q7M5RJWXCOejhnDcp/cMSy1tGBOKKGzZ1Gax/XR55kpE1Ea4YBqX0/OyNrnk8oQ+qvz1KqMQB9g1AXZJUV7VNuOqxyPCs2yKV1TRG22ALR2vy4ShHh9edr9NaWEdhjvM+2dTkqo4Hf7pih7rE+qbatcUaJ69z73gg+Fuj4RjMAAAAASUVORK5CYII=',
    rgba: '1Ju7lFmOOA1/xNaBos1GH0dkTWupPyOe0SnySNGsCd2+GrUZ9L8Cz3o7bX+4HYggjWJCgJ2yo1eqMIur' },
  { name: 'interlaced grey 1-bit', width: 5, height: 5,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAAFAQAAAAHSEyveAAAAHUlEQVR42mNgYGRgcmBuYGFgeMDoAGQdYMlgcAAAH4oDnX5l0oQAAAAASUVORK5CYII=',
    rgba: 'AAAA/wAAAP///////////wAAAP8AAAD///////////8AAAD//////////////////////wAAAP//////AAAA//////8AAAD/AAAA/wAAAP8AAAD/AAAA//////8AAAD//////w==' },
  { name: 'interlaced palette 2-bit + tRNS', width: 5, height: 5,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAAFAgMAAAGHBv7gAAAADFBMVEUKZXTIqQNACFU1Szxbs/QKAAAAAnRSTlP/AOW3MEoAAAAgSURBVHjaY2BgbGBiYHZgaWB4wWjAFMDcwDLjBUOLAwAzZAWBPHU2xwAAAABJRU5ErkJggg==',
    rgba: 'CmV0/wpldP/IqQMANUs8/0AIVf9ACFX/yKkDAEAIVf8KZXT/QAhV/zVLPP9ACFX/QAhV/wpldP9ACFX/QAhV/wpldP/IqQMACmV0/8ipAwAKZXT/NUs8/zVLPP8KZXT/CmV0/w==' },
  { name: 'interlaced rgb 16-bit, 6 IDAT chunks', width: 5, height: 5,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAAFEAIAAAElml1nAAAAIElEQVR42gGhAF7/AE1qhQgz+QHy5eYX0u8CcrM7khqJzd/qMDIgbYEAAAAgSURBVBvVA9Kz0EAmZwSGiFk4FGQAKuFhc4HAU6I8QgvzeaIcITyPEwAAACBJREFUrQalAaekVrgN0I046lKWlgLqf0Z5dqlUIDe/zRIDG/OGmUbjAAAAIElEQVSRXBf/IcJWaD0ZBGrUZk6iQUH7QgI4j4SqU6b1g/o8bnA7fDUAAAAgSURBVK+t6OhD/q+0KgCZ+48NRhSr9eUQTleML92lUD5UT8/BI4sShQAAAAxJREFUPfhAGNtqsIYYQUrcS0M+VAAAAABJRU5ErkJggg==',
    rgba: 'TYUz/6dWDf/S0Cb/NECj//Lm0v9qZqL/q6ja/y/7z/8paXz/EWcw/yphgf+RnIP/UzwL/4h3cP95HAb/mY9G/6vlTv+M3VD/VM89/0DbsP9yOxr/Y99Y/1gpOv+WAaH/zeob/w==' },
  { name: 'interlaced rgba 8-bit, ancillary chunks', width: 5, height: 5,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAAFCAYAAAH6aBZzAAAAD3RFWHRDb21tZW50AGZpeHR1cmWXD8ZYAAAAAnByVnQBAnN531IAAAB6SURBVHjaAW8AkP8AVNbWkAF3Fd/QAlnbv1Hg0PcdA3gBB70Ej7D0AwB4JmVqZq5K0aL4xYgB9W7zXea1VxkCL9AAabqXnU8DAFxX8CvjeJcE4hGo/lmrY1Hyg/+ZJXDDEPuwRvgADS9R/QH7I3GjOVxXsqqxnH00ViFncTQq0AV1PQAAAAd0SU1FB+oMBAwAADiDEXYAAAAASUVORK5CYII=',
    rgba: 'VNbWkPVu8114AQe92yNKdncV39DiEaj+O7wLTy0/CuhSr834TV8T8HgmZWokPvPGZq5K0ZW658Wi+MWIDS9R/QH7I3GjOVxXsqqxnH00ViFZ279REnvQUwex+8B+fVMj4ND3HQ==' },
  { name: 'interlaced grey+alpha 8-bit 3x2', width: 3, height: 2,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAMAAAACCAQAAAFAep4HAAAAGElEQVR42mNwr2GMs2XiecK8QUOu9F48ACKkBP3nA6jVAAAAAElFTkSuQmCC',
    rgba: 'R0dHfAwMDOReXl49sLCwKHZ2dokZGRmj' },
  // Rows filtered Average, Paeth, Average, Paeth (the plain fixtures above use None, Sub and Up):
  // the left, up and up-left bytes all in play, at 1, 3, 4 and 8 bytes per pixel and below a
  // byte, and Paeth picking each of its three predictors in every image.
  { name: 'grey 4-bit, Average and Paeth rows', width: 5, height: 4,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAAEBAAAAACmqEedAAAAGElEQVR42mMuaT3IMlvYgfkH4z0W321+AC/jBd8gOunVAAAAAElFTkSuQmCC',
    rgba: 'd3d3/0RERP+7u7v//////yIiIv8AAAD//////4iIiP93d3f/ZmZm////////////zMzM/0RERP93d3f/RERE/8zMzP8AAAD/IiIi/1VVVf8=' },
  { name: 'palette 2-bit, Average and Paeth rows', width: 5, height: 4,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAAEAgMAAAA7XR3TAAAADFBMVEUo+/dDojFgTIcbgcup4Va+AAAAFElEQVR42mMuOs7yxIGZr4Wlwx4AGaMDxS4NyEcAAAAASUVORK5CYII=',
    rgba: 'Q6Ix/xuBy/8o+/f/YEyH/yj79/9DojH/Q6Ix/0OiMf9gTIf/Q6Ix/yj79/8bgcv/YEyH/0OiMf8bgcv/G4HL/yj79/8o+/f/Q6Ix/yj79/8=' },
  { name: 'rgb 8-bit, Average and Paeth rows', width: 5, height: 4,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAAECAIAAADJUWIXAAAAS0lEQVR42gFAAL//A8XXFCKNxVl4UCLNNRANOASGxx7a0iIODA9uIT1zPisD4uCz6pDMY85c0+rwp2riBCJ0Lg6eycMQSFRytDK9TVLQG8nkYbhsAAAAAElFTkSuQmCC',
    rgba: 'xdcU/4T4z/+b9Lf/b0eQ/0cwgP9LnjL/Janx/zO13v+haPT/4oUf/wcvzP8A/Kr/fKYg/2Fxev9I5S7/KaP6/zealf8/qmj/k+Mu/8Wie/8=' },
  { name: 'grey+alpha 16-bit, Average and Paeth rows', width: 5, height: 4,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAAEEAQAAAC8quGIAAAAX0lEQVR42gFUAKv/A8U+11Wymxlm7m6NCx/mjdtqLfXVBIIQufgz0qz9iLbH6x6J541u9nc4A86V62kZgK29B7HUbVVjlQf54lqIBBZ0/DLFDiIGR9Kq34CnxPGkXkIrRFMrP+SVB5EAAAAASUVORK5CYII=',
    rgba: 'xcXF1xQUFIT4+PjPm5ub9Le3t29HR0eQR0dHMICAgEuenp4yJSUlqfHx8TO1tbXeoaGhaPT09OKFhYUfBwcHL8zMzAD8/PyqfHx8piAgIGE=' },
  { name: 'rgba 16-bit, Average and Paeth rows', width: 5, height: 4,
    png: 'iVBORw0KGgoAAAANSUhEUgAAAAUAAAAEEAYAAAAWoykDAAAAr0lEQVR42gGkAFv/A8U+11UUuoSQlqxkKZHusrw77Qiu+ikWS+xj+SJdGwMYe4UaS+WghPAELH5cOqFqWrupGTUiPxbupOQNtwxs9p8ZhabhCLWGe8+wVabsoH63lQP5JWHk7uN2N6UAuMIFRxcB3k12zkCCq0Up2huUy+hvGptLPsxJENkhBCMj5PkYAno/ny5c+1AdxMQdHKhVWYjw4X+4hgBBjpXLRdAOZ+rJbh3IwEzCybAQsAAAAABJRU5ErkJggg==',
    rgba: 'xdcUhPjPm/S3b0eQRzCAS54yJanxM7XeoWj04oUfBy/MAPyqfKYgYXF6SOUuKaP6N5qVP6pok+MuxaJ7lF5gXxCF8yMtQkwTKciNeG7WjOY=' },
];

/** The first pixel where two RGBA buffers differ, or null. */
function firstDifference(img: Rgba, expected: Uint8Array): string | null {
  if (img.data.length !== expected.length) return `${img.data.length} bytes, expected ${expected.length}`;
  for (let i = 0; i < expected.length; i += 4) {
    const got = Array.from(img.data.subarray(i, i + 4));
    const want = Array.from(expected.subarray(i, i + 4));
    if (got.some((v, k) => v !== want[k])) {
      const p = i / 4;
      return `pixel (${p % img.width}, ${Math.floor(p / img.width)}): got ${got} expected ${want}`;
    }
  }
  return null;
}

const CRC_TABLE = Array.from({ length: 256 }, (_, n) => {
  let c = n;
  for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
  return c >>> 0;
});

function crc(bytes: Uint8Array): number {
  let c = 0xffffffff;
  for (const b of bytes) c = CRC_TABLE[(c ^ b) & 0xff]! ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
}

/** One PNG chunk with its length and CRC. */
function chunk(type: string, data: Uint8Array | number[]): Buffer {
  const body = Buffer.concat([Buffer.from(type, 'latin1'), Buffer.from(data)]);
  const out = Buffer.alloc(body.length + 8);
  out.writeUInt32BE(body.length - 4, 0);
  body.copy(out, 4);
  out.writeUInt32BE(crc(body), body.length + 4);
  return out;
}

function ihdr(width: number, height: number, depth: number, type: number, interlace = 0): Buffer {
  const data = Buffer.alloc(13);
  data.writeUInt32BE(width, 0);
  data.writeUInt32BE(height, 4);
  data[8] = depth;
  data[9] = type;
  data[12] = interlace;
  return chunk('IHDR', data);
}

const SIGNATURE = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);

/** A PNG from its chunks: the signature, then IHDR, the given chunks and IEND. */
function png(header: Buffer, ...chunks: Buffer[]): Buffer {
  return Buffer.concat([SIGNATURE, header, ...chunks, chunk('IEND', [])]);
}

/** The IDAT chunk for unfiltered rows (each row gets filter byte 0). */
function idat(rows: number[][]): Buffer {
  return chunk('IDAT', deflateSync(Buffer.from(rows.flatMap((r) => [0, ...r]))));
}

/** The chunk types of a PNG, in order. */
function chunkTypes(file: Uint8Array): string[] {
  const buf = Buffer.from(file);
  const types: string[] = [];
  for (let at = 8; at < buf.length; at += buf.readUInt32BE(at) + 12) types.push(buf.toString('latin1', at + 4, at + 8));
  return types;
}

/** The filter byte of each row of a non-interlaced PNG with one IDAT. */
function rowFilters(file: Uint8Array, width: number, height: number): number[] {
  const buf = Buffer.from(file);
  let at = 8;
  while (buf.toString('latin1', at + 4, at + 8) !== 'IDAT') at += buf.readUInt32BE(at) + 12;
  const raw = inflateSync(buf.subarray(at + 8, at + 8 + buf.readUInt32BE(at)));
  return Array.from({ length: height }, (_, y) => raw[y * (width * 4 + 1)]!);
}

/** A deterministic pseudo-random image (a small LCG); a quarter of the pixels are transparent with colour kept. */
function noise(width: number, height: number, seed: number): Rgba {
  const img = blank(width, height);
  let s = seed >>> 0;
  for (let i = 0; i < img.data.length; i++) {
    s = (Math.imul(s, 1664525) + 1013904223) >>> 0;
    img.data[i] = s >>> 24;
  }
  for (let i = 3; i < img.data.length; i += 16) img.data[i] = 0;
  return img;
}

/** An image from a list of RGBA pixels, row by row. */
function image(width: number, height: number, pixels: number[][]): Rgba {
  return { width, height, data: Uint8Array.from(pixels.flat()) };
}

/** The filter the minimum-sum-of-absolute-differences rule picks for each row (ties: the lowest). */
function bestFilters(img: Rgba): number[] {
  const stride = img.width * 4;
  const d = img.data;
  return Array.from({ length: img.height }, (_, y) => {
    const sums = [0, 1, 2, 3, 4].map((filter) => {
      let sum = 0;
      for (let i = 0; i < stride; i++) {
        const x = d[y * stride + i]!;
        const a = i >= 4 ? d[y * stride + i - 4]! : 0;
        const b = y > 0 ? d[(y - 1) * stride + i]! : 0;
        const c = y > 0 && i >= 4 ? d[(y - 1) * stride + i - 4]! : 0;
        const p = a + b - c;
        const [pa, pb, pc] = [Math.abs(p - a), Math.abs(p - b), Math.abs(p - c)];
        const paeth = pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
        const v = (x - [0, a, b, (a + b) >> 1, paeth][filter]!) & 255;
        sum += v < 128 ? v : 256 - v;
      }
      return sum;
    });
    return sums.indexOf(Math.min(...sums));
  });
}

function pixel(img: Rgba, x: number, y: number): number[] {
  const i = (y * img.width + x) * 4;
  return Array.from(img.data.subarray(i, i + 4));
}

describe('decodePng against Pillow', () => {
  it.each(PILLOW_CASES)('$name', ({ name, width, height, png: file, rgba }) => {
    const img = decodePng(Buffer.from(file, 'base64'), name);
    expect([img.width, img.height]).toEqual([width, height]);
    expect(img.data).toBeInstanceOf(Uint8Array);
    expect(firstDifference(img, Buffer.from(rgba, 'base64'))).toBeNull();
  });

  it('covers every colour type and bit depth', () => {
    const kinds = new Set(
      PILLOW_CASES.map(({ png: file }) => {
        const buf = Buffer.from(file, 'base64');
        return `${buf[25]}/${buf[24]}`;
      }),
    );
    for (const kind of ['0/1', '0/2', '0/4', '0/8', '0/16', '2/8', '2/16', '3/1', '3/2', '3/4', '3/8', '4/8', '4/16', '6/8', '6/16']) {
      expect(kinds).toContain(kind);
    }
  });

  it('covers Sub, Up, Average and Paeth below a previous row in plain (not interlaced) images', () => {
    const channels: Record<number, number> = { 0: 1, 2: 3, 3: 1, 4: 2, 6: 4 };
    const used = new Set<number>();
    for (const { png: file, width, height } of PILLOW_CASES) {
      const buf = Buffer.from(file, 'base64');
      if (buf[28] !== 0) continue;
      let raw = Buffer.alloc(0);
      for (let at = 8; at < buf.length; at += buf.readUInt32BE(at) + 12) {
        if (buf.toString('latin1', at + 4, at + 8) === 'IDAT') raw = Buffer.concat([raw, buf.subarray(at + 8, at + 8 + buf.readUInt32BE(at))]);
      }
      raw = inflateSync(raw);
      const rowBytes = Math.ceil((width * channels[buf[25]!]! * buf[24]!) / 8);
      for (let y = 1; y < height; y++) used.add(raw[y * (rowBytes + 1)]!);
    }
    for (const filter of [1, 2, 3, 4]) expect(used).toContain(filter);
  });
});

describe('decodePng details', () => {
  it('compares tRNS with the unscaled sample for low grey depths', () => {
    // 2-bit grey 0, 1, 2, 3 with tRNS 2: only the third pixel is transparent.
    const img = decodePng(png(ihdr(4, 1, 2, 0), chunk('tRNS', [0, 2]), idat([[0b00011011]])));
    expect(Array.from(img.data)).toEqual([0, 0, 0, 255, 85, 85, 85, 255, 170, 170, 170, 0, 255, 255, 255, 255]);
  });

  it('compares tRNS with all 16 bits for 16-bit grey and RGB', () => {
    const grey = decodePng(png(ihdr(2, 1, 16, 0), chunk('tRNS', [0x12, 0x34]), idat([[0x12, 0x34, 0x12, 0x35]])));
    expect(Array.from(grey.data)).toEqual([0x12, 0x12, 0x12, 0, 0x12, 0x12, 0x12, 255]);
    const rgb = decodePng(
      png(
        ihdr(2, 1, 16, 2),
        chunk('tRNS', [1, 2, 3, 4, 5, 6]),
        idat([[1, 2, 3, 4, 5, 6, 1, 2, 3, 4, 5, 7]]),
      ),
    );
    expect(Array.from(rgb.data)).toEqual([1, 3, 5, 0, 1, 3, 5, 255]);
  });

  it('gives palette entries beyond a short tRNS full alpha', () => {
    const img = decodePng(
      png(ihdr(3, 1, 8, 3), chunk('PLTE', [10, 11, 12, 20, 21, 22, 30, 31, 32]), chunk('tRNS', [7]), idat([[0, 1, 2]])),
    );
    expect(Array.from(img.data)).toEqual([10, 11, 12, 7, 20, 21, 22, 255, 30, 31, 32, 255]);
  });

  it('skips the empty Adam7 passes of a 1 x 1 image', () => {
    const img = decodePng(png(ihdr(1, 1, 8, 6, 1), idat([[1, 2, 3, 4]])));
    expect(Array.from(img.data)).toEqual([1, 2, 3, 4]);
  });

  it('reads a Uint8Array view that does not start at its buffer', () => {
    const file = Buffer.from(PILLOW_CASES[0]!.png, 'base64');
    const padded = new Uint8Array(file.length + 5);
    padded.set(file, 5);
    const view = padded.subarray(5);
    expect(sameImage(decodePng(view), decodePng(file))).toBe(true);
  });
});

describe('decodePng errors', () => {
  const good = (): Buffer => Buffer.from(PILLOW_CASES.find((c) => c.name === 'rgba 8-bit')!.png, 'base64');

  it('checks every chunk CRC, naming the file and the chunk', () => {
    const file = good();
    const at = file.indexOf('IDAT', 0, 'latin1');
    file[at + 6] ^= 0x20; // a byte of the compressed data
    expect(() => decodePng(file, 'maps/level1.png')).toThrow(/^maps\/level1\.png: bad CRC in IDAT chunk/);
    const header = good();
    header[20] ^= 1; // the height
    expect(() => decodePng(header)).toThrow(/^png: bad CRC in IHDR chunk/);
  });

  it('checks the signature', () => {
    const file = good();
    file[1] = 0x51;
    expect(() => decodePng(file, 'a.png')).toThrow(/^a\.png: not a PNG file/);
    expect(() => decodePng(new Uint8Array(3), 'b.png')).toThrow(/^b\.png: not a PNG file/);
  });

  it('rejects truncated and malformed files', () => {
    const file = good();
    expect(() => decodePng(file.subarray(0, file.length - 12), 'x')).toThrow(/^x: no IEND chunk/);
    expect(() => decodePng(file.subarray(0, file.length - 20), 'x')).toThrow(/^x: truncated/);
    expect(() => decodePng(png(ihdr(1, 1, 4, 2), idat([[0]])), 'x')).toThrow(/^x: bit depth 4 is not valid for colour type 2/);
    expect(() => decodePng(png(ihdr(1, 1, 8, 5), idat([[0]])), 'x')).toThrow(/^x: unknown colour type 5/);
    expect(() => decodePng(png(ihdr(0, 1, 8, 6), idat([[]])), 'x')).toThrow(/^x: bad size 0 x 1/);
    expect(() => decodePng(png(ihdr(1, 1, 8, 3), idat([[0]])), 'x')).toThrow(/^x: palette image without a PLTE/);
    expect(() => decodePng(png(ihdr(1, 1, 8, 6)), 'x')).toThrow(/^x: no IDAT/);
    expect(() => decodePng(Buffer.concat([SIGNATURE, idat([[0]])]), 'x')).toThrow(/^x: the first chunk is IDAT, not IHDR/);
    expect(() => decodePng(png(ihdr(1, 1, 8, 6), chunk('ABCD', []), idat([[0, 0, 0, 0]])), 'x')).toThrow(
      /^x: unknown critical chunk ABCD/,
    );
    expect(() => decodePng(png(ihdr(1, 1, 8, 6), chunk('IDAT', [1, 2, 3])), 'x')).toThrow(/^x: bad image data/);
    expect(() => decodePng(png(ihdr(2, 2, 8, 6), idat([[1, 2, 3, 4, 5, 6, 7, 8]])), 'x')).toThrow(/^x: image data too short/);
    const badFilter = chunk('IDAT', deflateSync(Buffer.from([5, 1, 2, 3, 4])));
    expect(() => decodePng(png(ihdr(1, 1, 8, 6), badFilter), 'x')).toThrow(/^x: unknown row filter 5/);
    const palette = chunk('PLTE', [1, 2, 3, 4, 5, 6]);
    expect(() => decodePng(png(ihdr(1, 1, 8, 3), palette, idat([[2]])), 'x')).toThrow(/^x: palette index 2 out of range/);
  });

  it('rejects bad headers and chunks', () => {
    const file = good();
    const pixel = idat([[0, 0, 0, 0]]);
    expect(() => decodePng(SIGNATURE, 'x')).toThrow(/^x: no IHDR chunk/);
    expect(() => decodePng(Buffer.concat([SIGNATURE, ihdr(1, 1, 8, 6), pixel]), 'x')).toThrow(/^x: no IEND chunk/);
    expect(() => decodePng(Buffer.concat([file.subarray(0, file.length - 12), Buffer.from([0, 0, 0])]), 'x')).toThrow(
      /^x: truncated chunk header at byte \d+/,
    );
    expect(() => decodePng(png(ihdr(1, 1, 8, 6), ihdr(1, 1, 8, 6), pixel), 'x')).toThrow(/^x: more than one IHDR chunk/);
    expect(() => decodePng(png(chunk('IHDR', new Uint8Array(12)), pixel), 'x')).toThrow(/^x: IHDR is 12 bytes, not 13/);
    for (const [at, message] of [
      [10, /^x: unknown compression method 1/],
      [11, /^x: unknown filter method 1/],
      [12, /^x: unknown interlace method 2/],
    ] as const) {
      const header = Buffer.alloc(13);
      header.writeUInt32BE(1, 0);
      header.writeUInt32BE(1, 4);
      header[8] = 8;
      header[9] = 6;
      header[at] = at === 12 ? 2 : 1;
      expect(() => decodePng(png(chunk('IHDR', header), pixel), 'x')).toThrow(message);
    }
    expect(() => decodePng(png(ihdr(16385, 16384, 8, 6), pixel), 'x')).toThrow(/^x: image too large \(16385 x 16384\)/);
    expect(() => decodePng(png(ihdr(0x80000000, 1, 8, 6), pixel), 'x')).toThrow(/^x: bad size 2147483648 x 1/);
    expect(() => decodePng(png(ihdr(1, 1, 8, 3), chunk('PLTE', [1, 2, 3, 4]), idat([[0]])), 'x')).toThrow(
      /^x: bad PLTE length 4/,
    );
    expect(() => decodePng(png(ihdr(1, 1, 8, 6), chunk('ID4T', []), pixel), 'x')).toThrow(/^x: bad chunk type at byte 33/);
  });

  it('ignores whatever follows IEND, and tRNS where the colour type has an alpha channel', () => {
    const file = good();
    const after = decodePng(Buffer.concat([file, Buffer.from('not a chunk')]));
    expect(sameImage(after, decodePng(file))).toBe(true);
    const rgba = decodePng(png(ihdr(1, 1, 8, 6), chunk('tRNS', [1, 2, 3, 4, 5, 6]), idat([[1, 2, 3, 4]])));
    expect(Array.from(rgba.data)).toEqual([1, 2, 3, 4]);
  });

  it('refuses a zlib stream that inflates far past the last row, but ignores a few stray bytes', () => {
    // A 1 x 1 RGBA image holds 5 bytes of filtered data; this 1 KB stream inflates to 1 MiB.
    const bomb = chunk('IDAT', deflateSync(Buffer.alloc(1 << 20)));
    expect(bomb.length).toBeLessThan(2048);
    expect(() => decodePng(png(ihdr(1, 1, 8, 6), bomb), 'x')).toThrow(/^x: too much image data/);
    // Interlaced: the bound is the sum of the passes' rows (here 2 x 2: three passes of one pixel).
    const passes = [[0, 1, 1, 1, 1], [0, 2, 2, 2, 2], [0, 3, 3, 3, 3, 4, 4, 4, 4]].flat();
    const tooMuch = chunk('IDAT', deflateSync(Buffer.concat([Buffer.from(passes), Buffer.alloc(1 << 17)])));
    expect(() => decodePng(png(ihdr(2, 2, 8, 6, 1), tooMuch), 'x')).toThrow(/^x: too much image data/);
    // libpng only warns about extra data after the last row and Pillow ignores it: so does this decoder.
    const extra = chunk('IDAT', deflateSync(Buffer.from([0, 1, 2, 3, 4, 9, 9, 9])));
    expect(Array.from(decodePng(png(ihdr(1, 1, 8, 6), extra)).data)).toEqual([1, 2, 3, 4]);
  });
});

describe('a delivered environment atlas', () => {
  const file = readFileSync('godot/art/environment-ink/ch01_greenzone.png');

  it('decodes ch01_greenzone.png to 512 x 512 with transparent and opaque pixels', () => {
    const img = decodePng(file, 'ch01_greenzone.png');
    expect([img.width, img.height]).toEqual([512, 512]);
    let transparent = 0;
    let opaque = 0;
    for (let i = 3; i < img.data.length; i += 4) {
      if (img.data[i] === 0) transparent++;
      else if (img.data[i] === 255) opaque++;
    }
    expect(transparent).toBeGreaterThan(0);
    expect(opaque).toBeGreaterThan(0);
    // The same pixels as the tests' own RGBA-only decoder (tests/pngPixels.ts).
    const other = decodeDelivered('environment-ink/ch01_greenzone.png');
    expect(sameImage(img, { width: other.w, height: other.h, data: other.rgba })).toBe(true);
  });

  it('survives an encode / decode round trip', () => {
    const img = decodePng(file);
    const again = decodePng(encodePng(img));
    expect(sameImage(again, img)).toBe(true);
    expect(imageHash(again)).toBe(imageHash(img));
  });
});

describe('encodePng', () => {
  it('round-trips images of several shapes, colour under alpha 0 kept', () => {
    for (const [w, h, seed] of [
      [1, 1, 1],
      [37, 23, 2],
      [1, 17, 3],
      [64, 1, 4],
    ] as const) {
      const img = noise(w, h, seed);
      const back = decodePng(encodePng(img), `${w}x${h}`);
      expect(sameImage(back, img)).toBe(true);
    }
  });

  it('writes only IHDR, IDAT and IEND: 8-bit RGBA, not interlaced', () => {
    const file = encodePng(noise(5, 4, 9));
    expect(file.subarray(0, 8).equals(SIGNATURE)).toBe(true);
    expect(chunkTypes(file)).toEqual(['IHDR', 'IDAT', 'IEND']);
    expect([file.readUInt32BE(16), file.readUInt32BE(20)]).toEqual([5, 4]);
    expect(Array.from(file.subarray(24, 29))).toEqual([8, 6, 0, 0, 0]);
  });

  it('is deterministic', () => {
    const img = noise(31, 19, 7);
    const copy = { width: img.width, height: img.height, data: img.data.slice() };
    const a = encodePng(img);
    expect(encodePng(img).equals(a)).toBe(true);
    expect(encodePng(copy).equals(a)).toBe(true);
  });

  it('picks each row filter by the minimum sum of absolute differences', () => {
    // A horizontal ramp: Sub leaves constant small steps; Up then leaves zeros on repeated rows.
    const ramp = blank(16, 3);
    for (let y = 0; y < 3; y++) for (let x = 0; x < 16; x++) ramp.data.set([x * 3, x * 5, x * 7, 255], (y * 16 + x) * 4);
    expect(rowFilters(encodePng(ramp), 16, 3)).toEqual([1, 2, 2]);
    // A blank image: every filter leaves zeros, and ties go to the lowest filter, None.
    const flat = blank(8, 2);
    expect(rowFilters(encodePng(flat), 8, 2)).toEqual([0, 0]);
    // A noisy row repeated: Up and Paeth both leave zeros below it, and the tie goes to Up.
    const repeated = noise(12, 4, 5);
    for (let y = 1; y < 4; y++) repeated.data.copyWithin(y * 48, 0, 48);
    expect(rowFilters(encodePng(repeated), 12, 4).slice(1)).toEqual([2, 2, 2]);
    // Each row the one above plus one: Up leaves ones, Paeth (predicting exactly) ones or zeros.
    const rising = noise(12, 4, 5);
    for (let y = 1; y < 4; y++) for (let i = 0; i < 48; i++) rising.data[y * 48 + i] = (rising.data[i]! + y) & 255;
    expect(rowFilters(encodePng(rising), 12, 4).slice(1)).toEqual([4, 4, 4]);
  });

  it('follows the rule on every row of a real atlas and of noise', () => {
    const atlas = decodePng(readFileSync('godot/art/environment-ink/ch01_greenzone.png'));
    const filters = rowFilters(encodePng(atlas), atlas.width, atlas.height);
    expect(filters).toEqual(bestFilters(atlas));
    expect(new Set(filters).size).toBeGreaterThan(1);
    const random = noise(20, 9, 11);
    expect(rowFilters(encodePng(random), 20, 9)).toEqual(bestFilters(random));
  });

  it('rejects empty images and wrong data lengths', () => {
    expect(() => encodePng(blank(0, 3))).toThrow(/0 x 3/);
    expect(() => encodePng({ width: 2, height: 2, data: new Uint8Array(15) })).toThrow(/15 bytes/);
  });
});

describe('blank, crop, blit', () => {
  // A 3 x 2 image whose pixel (x, y) is [x, y, 9, 255].
  const src = (): Rgba =>
    image(3, 2, [
      [0, 0, 9, 255],
      [1, 0, 9, 255],
      [2, 0, 9, 255],
      [0, 1, 9, 255],
      [1, 1, 9, 255],
      [2, 1, 9, 255],
    ]);
  const CLEAR = [0, 0, 0, 0];

  it('blank is transparent', () => {
    const img = blank(3, 2);
    expect([img.width, img.height, img.data.length]).toEqual([3, 2, 24]);
    expect(img.data.every((v) => v === 0)).toBe(true);
    expect(blank(0, 0).data.length).toBe(0);
    expect(() => blank(-1, 2)).toThrow(/bad size/);
  });

  it('crop copies the inside and leaves the outside transparent', () => {
    expect(sameImage(crop(src(), 0, 0, 3, 2), src())).toBe(true);
    const inner = crop(src(), 1, 1, 2, 1);
    expect([pixel(inner, 0, 0), pixel(inner, 1, 0)]).toEqual([
      [1, 1, 9, 255],
      [2, 1, 9, 255],
    ]);
    const around = crop(src(), -1, -1, 5, 4);
    expect([around.width, around.height]).toEqual([5, 4]);
    for (let y = 0; y < 4; y++) {
      for (let x = 0; x < 5; x++) {
        const inside = x >= 1 && x <= 3 && y >= 1 && y <= 2;
        expect(pixel(around, x, y)).toEqual(inside ? [x - 1, y - 1, 9, 255] : CLEAR);
      }
    }
    expect(crop(src(), 5, 0, 2, 2).data.every((v) => v === 0)).toBe(true);
    expect(crop(src(), 2, 1, 3, 3).data.slice(0, 4)).toEqual(Uint8Array.from([2, 1, 9, 255]));
  });

  it('blit clips on the source and on the destination, without blending', () => {
    const dst = blank(4, 3);
    dst.data.fill(200);
    // Source rectangle from (-1, 0), 3 wide: only source columns 0..1 exist; they land at x 2..3.
    blit(dst, src(), -1, 0, 3, 2, 1, 0);
    expect(pixel(dst, 1, 0)).toEqual([200, 200, 200, 200]);
    expect([pixel(dst, 2, 0), pixel(dst, 3, 0), pixel(dst, 2, 1), pixel(dst, 3, 1)]).toEqual([
      [0, 0, 9, 255],
      [1, 0, 9, 255],
      [0, 1, 9, 255],
      [1, 1, 9, 255],
    ]);
    expect(pixel(dst, 2, 2)).toEqual([200, 200, 200, 200]);

    // Destination off the top-left: only the bottom-right source pixel lands, at (0, 0).
    const corner = blank(2, 2);
    blit(corner, src(), 0, 0, 3, 2, -2, -1);
    expect([pixel(corner, 0, 0), pixel(corner, 1, 0), pixel(corner, 0, 1)]).toEqual([[2, 1, 9, 255], CLEAR, CLEAR]);

    // Transparent source pixels replace opaque ones.
    const over = blank(1, 1);
    over.data.fill(255);
    blit(over, blank(1, 1), 0, 0, 1, 1, 0, 0);
    expect(pixel(over, 0, 0)).toEqual(CLEAR);

    // Entirely outside either image: nothing changes.
    const untouched = src();
    blit(untouched, blank(2, 2), 0, 0, 2, 2, 3, 0);
    blit(untouched, blank(2, 2), 2, 2, 2, 2, 0, 0);
    blit(untouched, blank(2, 2), 0, 0, 2, 2, -2, 0);
    expect(sameImage(untouched, src())).toBe(true);
  });

  it('blit inside one image copies the original pixels', () => {
    const img = src();
    blit(img, img, 0, 0, 3, 2, 1, 1);
    expect([pixel(img, 0, 0), pixel(img, 1, 1), pixel(img, 2, 1)]).toEqual([
      [0, 0, 9, 255],
      [0, 0, 9, 255],
      [1, 0, 9, 255],
    ]);
    // Shifting rows down over themselves: row 2 gets the old row 1, not a second copy of row 0.
    const column = image(1, 3, [
      [1, 1, 1, 1],
      [2, 2, 2, 2],
      [3, 3, 3, 3],
    ]);
    blit(column, column, 0, 0, 1, 2, 0, 1);
    expect(Array.from(column.data)).toEqual([1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2]);
    // And left over themselves inside a row.
    const row = image(3, 1, [
      [1, 1, 1, 1],
      [2, 2, 2, 2],
      [3, 3, 3, 3],
    ]);
    blit(row, row, 1, 0, 2, 1, 0, 0);
    expect(Array.from(row.data)).toEqual([2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 3]);
  });
});

describe('sameImage and imageHash', () => {
  it('tell images apart by size as well as bytes', () => {
    const bytes = [1, 2, 3, 4, 5, 6, 7, 8];
    const wide = { width: 2, height: 1, data: Uint8Array.from(bytes) };
    const tall = { width: 1, height: 2, data: Uint8Array.from(bytes) };
    expect(sameImage(wide, tall)).toBe(false);
    expect(imageHash(wide)).not.toBe(imageHash(tall));
    const view = new Uint8Array(12);
    view.set(bytes, 4);
    const shifted = { width: 2, height: 1, data: view.subarray(4) };
    expect(sameImage(wide, shifted)).toBe(true);
    expect(imageHash(shifted)).toBe(imageHash(wide));
    const changed = { width: 2, height: 1, data: Uint8Array.from(bytes) };
    changed.data[7] = 9;
    expect(sameImage(wide, changed)).toBe(false);
  });

  it('hash the width, height (32-bit big-endian) and data with SHA-1', () => {
    // Python: hashlib.sha1(b'\0\0\0\1\0\0\0\1' + b'\0' * 4).hexdigest()
    expect(imageHash(blank(1, 1))).toBe('b82e377b94340f336f7b4eb7b7358e5552727efd');
    expect(imageHash({ width: 2, height: 1, data: Uint8Array.from([1, 2, 3, 4, 5, 6, 7, 8]) })).toBe(
      '12d6b7a1689dab828baebaf029a6e626672f784b',
    );
  });
});
