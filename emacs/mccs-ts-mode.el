;;; mccs-ts-mode.el --- Major mode for ddcutil user defined feature files using tree-sitter -*- lexical-binding: t; -*-

;; Author: LLM <llm@example.org>
;; URL: https://github.com/cweiske/tree-sitter-mccs
;; Version: 0.1.0
;; Package-Requires: ((emacs "29.1"))
;; Keywords: languages, hardware, data
;; SPDX-License-Identifier: CC0-1.0

;;; Commentary:

;; Major mode for ddcutil's user defined feature files (.mccs) based on
;; the tree-sitter-mccs grammar.  See https://www.ddcutil.com/udf/
;;
;; Features:
;; - syntax highlighting
;; - indentation of ATTRS and VALUE lines below their FEATURE_CODE line
;; - comments with M-;
;; - imenu with all features
;; - defun navigation (C-M-a, C-M-e) and which-function over features
;; - outline-minor-mode folding of features (Emacs 30+)
;;
;; Install the grammar once with:
;;
;;   M-x treesit-install-language-grammar RET mccs RET

;;; Code:

(require 'treesit)
(eval-when-compile (require 'rx))

(declare-function treesit-parser-create "treesit.c")
(declare-function treesit-node-type "treesit.c")
(declare-function treesit-node-text "treesit.c")
(declare-function treesit-node-child-by-field-name "treesit.c")

(add-to-list
 'treesit-language-source-alist
 '(mccs "https://github.com/cweiske/tree-sitter-mccs")
 t)

(defgroup mccs-ts nil
  "Major mode for ddcutil user defined feature files using tree-sitter."
  :group 'languages
  :prefix "mccs-ts-")

(defcustom mccs-ts-mode-indent-offset 2
  "Number of spaces to indent ATTRS and VALUE lines of a feature."
  :type 'integer
  :safe #'integerp
  :group 'mccs-ts)

;;; Font lock

(defun mccs-ts-mode--font-lock-settings ()
  "Return the tree-sitter font-lock settings for `mccs-ts-mode'."
  (treesit-font-lock-rules
   :language 'mccs
   :feature 'comment
   '((comment) @font-lock-comment-face)

   :language 'mccs
   :feature 'keyword
   '(["MFG_ID" "MODEL" "PRODUCT_CODE" "MCCS_VERSION" "VCP_VERSION"
      "FEATURE_CODE" "ATTRS" "VALUE"]
     @font-lock-keyword-face)

   :language 'mccs
   :feature 'definition
   '((feature_name) @font-lock-function-name-face)

   :language 'mccs
   :feature 'monitor
   '((manufacturer_id) @font-lock-constant-face
     (model_name) @font-lock-string-face)

   :language 'mccs
   :feature 'attribute
   '((attribute) @font-lock-builtin-face)

   :language 'mccs
   :feature 'number
   '([(integer) (version) (feature_code) (number)] @font-lock-number-face)

   :language 'mccs
   :feature 'string
   '((description) @font-lock-string-face)

   :language 'mccs
   :feature 'error
   :override t
   '((ERROR) @font-lock-warning-face)))

;;; Indentation

(defvar mccs-ts-mode--indent-rules
  `((mccs
     ((parent-is ,(rx bos "feature" eos)) parent-bol mccs-ts-mode-indent-offset)
     (catch-all column-0 0)))
  "Tree-sitter indentation rules for `mccs-ts-mode'.
Lines inside a feature are indented, everything else starts at
column 0.")

;;; Feature names

(defun mccs-ts-mode--defun-name (node)
  "Return a name for feature NODE, e.g. \"60 Input Source\"."
  (when (equal (treesit-node-type node) "feature")
    (let ((code (treesit-node-child-by-field-name node "code"))
          (name (treesit-node-child-by-field-name node "name")))
      (mapconcat #'identity
                 (delq nil (list (and code (treesit-node-text code t))
                                 (and name (treesit-node-text name t))))
                 " "))))

;;; Mode

;;;###autoload
(define-derived-mode mccs-ts-mode prog-mode "MCCS"
  "Major mode for ddcutil user defined feature files, powered by tree-sitter."
  :group 'mccs-ts

  ;; Lines whose first word starts with "#" or "*" are comments.
  (setq-local comment-start "# ")
  (setq-local comment-end "")
  (setq-local comment-start-skip (rx (or "#" "*") (* (syntax whitespace))))
  (setq-local indent-tabs-mode nil)

  (when (treesit-ready-p 'mccs)
    (treesit-parser-create 'mccs)

    ;; Font lock
    (setq-local treesit-font-lock-settings
                (mccs-ts-mode--font-lock-settings))
    (setq-local treesit-font-lock-feature-list
                '((comment definition)
                  (keyword monitor)
                  (attribute number string)
                  (error)))

    ;; Indentation
    (setq-local treesit-simple-indent-rules mccs-ts-mode--indent-rules)

    ;; Navigation and which-function
    (setq-local treesit-defun-type-regexp (rx bos "feature" eos))
    (setq-local treesit-defun-name-function #'mccs-ts-mode--defun-name)
    (setq-local treesit-thing-settings
                `((mccs
                   (sentence ,(rx bos (or "manufacturer" "model" "product_code"
                                          "mccs_version" "attributes" "value")
                                  eos)))))

    ;; Imenu
    (setq-local treesit-simple-imenu-settings
                `(("Feature" ,(rx bos "feature" eos) nil nil)))

    ;; Folding with outline-minor-mode (Emacs 30+)
    (setq-local treesit-outline-predicate (rx bos "feature" eos))

    (treesit-major-mode-setup)))

;;;###autoload
(add-to-list 'auto-mode-alist (cons (rx ".mccs" eos) 'mccs-ts-mode))

(provide 'mccs-ts-mode)

;;; mccs-ts-mode.el ends here
