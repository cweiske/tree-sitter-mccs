/**
 * @file ddcutil user defined features (.mccs) grammar for tree-sitter
 * @author LLM <llm@example.org>
 * @license CC0-1.0
 */

/// <reference types="tree-sitter-cli/dsl" />
// @ts-check

export default grammar({
  name: "mccs",

  rules: {
    // TODO: add the actual grammar rules
    source_file: $ => "hello"
  }
});
