// Package cli is stile's command-line adapter: it reads the arguments, picks
// the command, and maps the outcome to the exit-code contract. It holds no MCP
// and no furrow logic. main is just os.Exit(cli.Execute()).
//
// The standard library's flag package parses the arguments. stile has a
// handful of commands and no shell-completion surface, so a CLI framework
// would be its only dependency.
package cli

import (
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"os"

	"github.com/akira-toriyama/stile/internal/version"
)

// stile's exit-code contract. `stile --help` prints it: usage is built from
// these constants, so the help text cannot drift from the codes, and the README
// points to --help rather than keeping a copy.
const (
	codeOK       = 0
	codeUsage    = 2
	codeInternal = 3
)

var usage = fmt.Sprintf(`stile is an MCP server for furrow.

Usage:
  stile <command> [flags]

Commands:
  version   Print the build identity (--json for the structured form)
  help      Print this help

Flags:
  -h, --help      Print this help
  -v, --version   Print the build identity on one line

Exit codes:
  %d  ok
  %d  usage or validation error
  %d  internal or I/O error

Errors go to stderr; stdout carries only the payload.
`, codeOK, codeUsage, codeInternal)

// exitError couples an error with the exit code stile should return for it.
type exitError struct {
	code int
	err  error
}

func (e *exitError) Error() string { return e.err.Error() }
func (e *exitError) Unwrap() error { return e.err }

func usageErr(format string, a ...any) error {
	return &exitError{code: codeUsage, err: fmt.Errorf(format, a...)}
}

func internalErr(format string, a ...any) error {
	return &exitError{code: codeInternal, err: fmt.Errorf(format, a...)}
}

// Execute runs stile on the process streams and returns its exit code — the
// one call main makes. The body is execute, which takes the streams as
// parameters so the exit-code mapping is testable without swapping os.*.
func Execute() int {
	return execute(os.Args[1:], os.Stdout, os.Stderr)
}

// execute runs one command and maps the outcome to the exit-code contract.
// Errors are printed to stderr (never stdout), so stdout stays pure payload.
func execute(args []string, stdout, stderr io.Writer) int {
	err := run(args, stdout)
	if err == nil {
		return codeOK
	}
	fmt.Fprintln(stderr, "stile: "+err.Error())
	var ee *exitError
	if errors.As(err, &ee) {
		return ee.code
	}
	return codeInternal
}

func run(args []string, stdout io.Writer) error {
	if len(args) == 0 {
		return usageErr("a command is required (see stile --help)")
	}
	switch args[0] {
	case "-h", "--help", "help":
		fmt.Fprint(stdout, usage)
		return nil
	case "-v", "--version":
		fmt.Fprintln(stdout, "stile "+version.Get().Human())
		return nil
	case "version":
		return runVersion(args[1:], stdout)
	default:
		return usageErr("unknown command %q (see stile --help)", args[0])
	}
}

func runVersion(args []string, stdout io.Writer) error {
	fs := flag.NewFlagSet("version", flag.ContinueOnError)
	fs.SetOutput(io.Discard) // execute prints the one diagnostic line
	asJSON := fs.Bool("json", false, "print the build identity as one JSON object")
	if err := fs.Parse(args); err != nil {
		return usageErr("version: %v", err)
	}
	if fs.NArg() > 0 {
		return usageErr("version: unexpected argument %q", fs.Arg(0))
	}
	info := version.Get()
	if !*asJSON {
		fmt.Fprintln(stdout, "stile "+info.Human())
		return nil
	}
	if err := json.NewEncoder(stdout).Encode(info); err != nil {
		return internalErr("version: write: %v", err)
	}
	return nil
}
