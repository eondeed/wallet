// rwa 是图形钱包的后台，由图形钱包的外壳启动：
//
//	rwa serve --stdio
//
// 它在标准输入输出上逐行收发 JSON，协议见 walletapp/serve.go。口令随请求传入，只用来解开
// 密钥文件；解开的私钥留在本进程的内存里，上锁、闲置超时或进程退出时丢弃。
//
// 密钥库、签名、资料包和审计都直接用链仓库（chain/）里的代码，和命令行钱包是同一份，
// 两边也共用一个钱包目录。
package main

import (
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"slices"

	"eondeed/wallet/walletapp"
)

func main() {
	if err := run(os.Args[1:]); err != nil {
		fmt.Fprintln(os.Stderr, "错误:", err)
		os.Exit(1)
	}
}

// 钱包目录和节点地址从环境变量 RWA_HOME、RWA_RPC 取，不设就用 ~/.rwa 和编进来的默认地址。
func run(args []string) error {
	if !slices.Equal(args, []string{"serve", "--stdio"}) {
		return errors.New("用法: rwa serve --stdio（由图形钱包启动，不需要手工执行）")
	}
	home := os.Getenv("RWA_HOME")
	if home == "" {
		dir, err := os.UserHomeDir()
		if err != nil {
			return err
		}
		home = filepath.Join(dir, ".rwa")
	}
	svc, err := walletapp.Open(home, os.Getenv("RWA_RPC"))
	if err != nil {
		return err
	}
	return walletapp.Serve(svc, os.Stdin, os.Stdout)
}
