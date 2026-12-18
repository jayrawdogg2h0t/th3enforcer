#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/dist/bin"
mkdir -p "$OUT" "$ROOT/build-scripts/src/nslookup"
cat > "$ROOT/build-scripts/src/nslookup/main.go" << 'GO'
package main
import (
	"fmt"
	"net"
	"os"
	"strings"
)
func main() {
	if len(os.Args) < 2 {
		fmt.Println("Usage: nslookup <host> [server]")
		os.Exit(2)
	}
	host := os.Args[1]
	server := ""
	if len(os.Args) > 2 { server = os.Args[2] }
	resolver := net.DefaultResolver
	if server != "" {
		if !strings.Contains(server, ":") { server = server + ":53" }
		resolver = &net.Resolver{
			PreferGo: true,
			Dial: func(ctx net.Context, network, address string) (net.Conn, error) {
				d := net.Dialer{}
				return d.DialContext(ctx, "udp", server)
			},
		}
	}
	ips, err := resolver.LookupHost(contextBackground(), host)
	if err != nil {
		fmt.Fprintln(os.Stderr, "lookup error:", err)
		os.Exit(1)
	}
	if server != "" { fmt.Println("Server:", server) }
	fmt.Println("Name:", host)
	for _, ip := range ips { fmt.Println("Address:", ip) }
	cnames, err := resolver.LookupCNAME(contextBackground(), host)
	if err == nil && cnames != "" && cnames != host+"." {
		fmt.Println("CNAME:", cnames)
	}
}
GO
# fix: need context
cat > "$ROOT/build-scripts/src/nslookup/main.go" << 'GO'
package main
import (
	"context"
	"fmt"
	"net"
	"os"
	"strings"
	"time"
)
func main() {
	if len(os.Args) < 2 {
		fmt.Println("Usage: nslookup <host> [server]")
		os.Exit(2)
	}
	host := os.Args[1]
	server := ""
	if len(os.Args) > 2 { server = os.Args[2] }
	resolver := net.DefaultResolver
	if server != "" {
		if !strings.Contains(server, ":") { server = server + ":53" }
		resolver = &net.Resolver{
			PreferGo: true,
			Dial: func(ctx context.Context, network, address string) (net.Conn, error) {
				d := net.Dialer{Timeout: 5 * time.Second}
				return d.DialContext(ctx, "udp", server)
			},
		}
	}
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	ips, err := resolver.LookupHost(ctx, host)
	if err != nil {
		fmt.Fprintln(os.Stderr, "lookup error:", err)
		os.Exit(1)
	}
	if server != "" { fmt.Println("Server:", server) }
	fmt.Println("Name:", host)
	for _, ip := range ips { fmt.Println("Address:", ip) }
	cname, err := resolver.LookupCNAME(ctx, host)
	if err == nil && cname != "" && cname != host+"." {
		fmt.Println("CNAME:", cname)
	}
}
GO
export CGO_ENABLED=0
GOOS=linux GOARCH=arm64 go build -trimpath -ldflags="-s -w" -o "$OUT/nslookup-aarch64-linux" "$ROOT/build-scripts/src/nslookup/main.go"
GOOS=android GOARCH=arm64 go build -trimpath -ldflags="-s -w" -o "$OUT/nslookup-android-arm64" "$ROOT/build-scripts/src/nslookup/main.go"
echo "Built:"
ls -lh "$OUT"/nslookup-*
