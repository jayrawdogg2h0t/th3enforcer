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
