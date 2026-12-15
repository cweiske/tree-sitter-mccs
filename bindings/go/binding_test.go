package tree_sitter_mccs_test

import (
	"testing"

	tree_sitter "github.com/tree-sitter/go-tree-sitter"
	tree_sitter_mccs "github.com/cweiske/tree-sitter-mccs/bindings/go"
)

func TestCanLoadGrammar(t *testing.T) {
	language := tree_sitter.NewLanguage(tree_sitter_mccs.Language())
	if language == nil {
		t.Errorf("Error loading ddcutil MCCS grammar")
	}
}
