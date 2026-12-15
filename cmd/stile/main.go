// Command stile is an MCP server for furrow: it lets a Claude project chat,
// which has no shell, reach a furrow board through a custom connector.
//
// All logic lives in internal/{cli,version}; main only maps the CLI's resolved
// exit code to the process. See the README for the exit-code contract.
package main

import (
	"os"

	"github.com/akira-toriyama/stile/internal/cli"
)

func main() {
	os.Exit(cli.Execute())
}
