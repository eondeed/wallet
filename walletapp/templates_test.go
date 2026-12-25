package walletapp

import (
	"bytes"
	"os"
	"testing"
)

// 界面的表单和签发前的检查必须按同一份仓单模板来。
func TestSameTemplates(t *testing.T) {
	form, err := os.ReadFile("../src/templates.json")
	if err != nil {
		t.Fatal(err)
	}
	check, err := os.ReadFile("../chain/internal/doctemplate/templates.json")
	if err != nil {
		t.Fatal(err)
	}
	if !bytes.Equal(form, check) {
		t.Fatal("src/templates.json 和 chain/internal/doctemplate/templates.json 不同，把链仓库的那份复制过来")
	}
}
