/**
 * @file ddcutil user defined features (.mccs) grammar for tree-sitter
 * @author LLM <llm@example.org>
 * @license CC0-1.0
 *
 * ddcutil reads monitor specific feature definitions from files named
 * <mfg_id>-<model>-<product_code>.mccs, see https://www.ddcutil.com/udf/
 *
 *   MFG_ID       DEL
 *   MODEL        DELL U2222
 *   PRODUCT_CODE 16485
 *   MCCS_VERSION 2.2
 *   FEATURE_CODE 60 Input Source
 *     ATTRS NC RW
 *     VALUE x0f DisplayPort
 *
 * The rules follow ddcutil's parser (src/base/dynamic_features.c):
 * - The file is line based; leading and trailing whitespace is ignored.
 * - Lines whose first word starts with "#" or "*" are comments.
 * - Keywords and attributes are case-sensitive.
 * - ATTRS and VALUE lines belong to the preceding FEATURE_CODE line.
 * - Feature codes are hexadecimal: "60", "x60", "0x60" or "60h".
 * - Values are decimal unless written as "x0f", "0x0f" or "0fh".
 */

/// <reference types="tree-sitter-cli/dsl" />
// @ts-check

// Hexadecimal digits with an "x"/"0x" prefix or "h" suffix
const MARKED_HEX = '([xX]|0[xX])[0-9A-Fa-f]+|[0-9A-Fa-f]+[hH]';

// Free text up to the end of the line, without surrounding whitespace
const REST_OF_LINE = /[^ \t\r\n]([^\r\n]*[^ \t\r\n])?/;

/**
 * A line consisting of a keyword followed by its arguments,
 * each separated by whitespace.
 *
 * @param {GrammarSymbols<string>} $
 * @param {RuleOrLiteral} keyword
 * @param {...RuleOrLiteral} args
 * @returns {SeqRule}
 */
const line = ($, keyword, ...args) => seq(
  keyword,
  ...args.flatMap((arg) => [$._ws, arg]),
);

export default grammar({
  name: 'mccs',

  // Whitespace separates the fields of a line and is handled explicitly
  extras: _ => [],

  // Whether a line break continues a feature (ATTRS, VALUE, comment)
  // or ends it is only known from the line after it.
  conflicts: $ => [
    [$.feature],
  ],

  rules: {
    // Lines are separated (not terminated) by newlines,
    // so that files without a trailing newline parse cleanly.
    source_file: $ => seq(
      optional($._blank),
      optional(seq(
        $._item,
        repeat(seq($._eol, $._item)),
        optional($._eol),
      )),
    ),

    _item: $ => choice(
      $.comment,
      $.manufacturer,
      $.model,
      $.product_code,
      $.mccs_version,
      $.feature,
    ),

    // "#" or "*" at the beginning of a line
    comment: _ => /[#*][^\r\n]*/,

    // 3 character manufacturer id from the EDID, e.g. "DEL"
    manufacturer: $ => line(
      $,
      'MFG_ID',
      field('value', $.manufacturer_id),
    ),

    manufacturer_id: _ => /[^ \t\r\n]+/,

    // Model name from the EDID; may contain spaces
    model: $ => line(
      $,
      'MODEL',
      field('value', $.model_name),
    ),

    model_name: _ => REST_OF_LINE,

    // Product code from the EDID, decimal
    product_code: $ => line(
      $,
      'PRODUCT_CODE',
      field('value', $.integer),
    ),

    integer: _ => /[0-9]+/,

    // VCP_VERSION is an alias of MCCS_VERSION in ddcutil
    mccs_version: $ => line(
      $,
      choice('MCCS_VERSION', 'VCP_VERSION'),
      field('value', $.version),
    ),

    version: _ => /[0-9]+\.[0-9]+/,

    // FEATURE_CODE 60 Input Source
    feature: $ => seq(
      line(
        $,
        'FEATURE_CODE',
        field('code', $.feature_code),
        field('name', $.feature_name),
      ),
      repeat(seq(
        $._eol,
        choice(
          // Comments after the last ATTRS or VALUE line are top-level
          prec.dynamic(-1, $.comment),
          field('attributes', $.attributes),
          field('value', $.value),
        ),
      )),
    ),

    // Always hexadecimal, with or without marker
    feature_code: _ => new RegExp(`${MARKED_HEX}|[0-9A-Fa-f]+`),

    feature_name: _ => REST_OF_LINE,

    // ATTRS NC RW
    attributes: $ => seq(
      'ATTRS',
      repeat1(seq($._ws, $.attribute)),
    ),

    // RW/RO/WO: access; C/CCONT/NC/SNC/XNC/T: feature type
    attribute: _ => token(choice(
      'RW', 'RO', 'WO',
      'C', 'CCONT', 'NC', 'SNC', 'XNC', 'T',
    )),

    // VALUE x0f DisplayPort
    value: $ => line(
      $,
      'VALUE',
      field('code', $.number),
      field('description', $.description),
    ),

    // Decimal unless marked as hexadecimal
    number: _ => new RegExp(`${MARKED_HEX}|[0-9]+`),

    description: _ => REST_OF_LINE,

    _ws: _ => /[ \t]+/,

    // Line break(s), together with trailing whitespace of the line
    // before, blank lines and indentation of the next line
    _eol: _ => /[ \t]*\r?\n[ \t\r\n]*/,

    // Whitespace and blank lines at the beginning of the file
    _blank: _ => /[ \t\r\n]+/,
  },
});
