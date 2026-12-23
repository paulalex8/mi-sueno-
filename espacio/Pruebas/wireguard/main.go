package main

import (
	"bytes"
	"crypto/rand"
	"encoding/base64"
	"encoding/hex"
	"fmt"
	"io"
	"net/netip"
	"os"
	"strconv"
	"strings"
	"time"

	"golang.zx2c4.com/wireguard/conn"
	"golang.zx2c4.com/wireguard/device"
	"golang.zx2c4.com/wireguard/tun/netstack"
)

func ve(e error) {
	if e != nil {
		fmt.Println("MAL", e)
		os.Exit(1)
	}
}

// lee el mismo .conf que se le da a la app de WireGuard y usa el mismo motor (wireguard-go)
func main() {
	b, e := os.ReadFile(os.Args[1])
	ve(e)
	v := map[string]string{}
	for _, l := range strings.Split(string(b), "\n") {
		if i := strings.Index(l, " = "); i > 0 {
			v[l[:i]] = l[i+3:]
		}
	}
	h := func(k string) string { x, e := base64.StdEncoding.DecodeString(v[k]); ve(e); return hex.EncodeToString(x) }
	mtu, _ := strconv.Atoi(os.Args[2])
	seg, _ := strconv.Atoi(os.Args[3])
	t, n, e := netstack.CreateNetTUN([]netip.Addr{netip.MustParsePrefix(v["Address"]).Addr()}, nil, mtu)
	ve(e)
	d := device.NewDevice(t, conn.NewDefaultBind(), device.NewLogger(device.LogLevelError, "wg "))
	ve(d.IpcSet("private_key=" + h("PrivateKey") + "\npublic_key=" + h("PublicKey") + "\nallowed_ip=" + v["AllowedIPs"] + "\nendpoint=" + v["Endpoint"] + "\n"))
	ve(d.Up())
	// "remotepairingd": oye en el iPhone, en todas las direcciones
	l, e := n.ListenTCPAddrPort(netip.MustParseAddrPort("10.7.0.10:49152"))
	ve(e)
	go func() {
		for {
			c, e := l.Accept()
			if e != nil {
				return
			}
			go func() { fmt.Println("llega de", c.RemoteAddr()); io.Copy(c, c); c.Close() }()
		}
	}()
	fin := time.Now().Add(time.Duration(seg) * time.Second)
	for i := 0; i == 0 || time.Now().Before(fin); i++ {
		t0 := time.Now()
		c, e := n.DialTCPAddrPort(netip.MustParseAddrPort("10.7.0.1:49152"))
		ve(e)
		tc := time.Since(t0)
		m := make([]byte, 20<<20)
		rand.Read(m)
		go c.Write(m)
		r := make([]byte, len(m))
		_, e = io.ReadFull(c, r)
		ve(e)
		if !bytes.Equal(m, r) {
			fmt.Println("MAL: llego distinto")
			os.Exit(1)
		}
		fmt.Printf("bien %d: conecta %v, 20 MB ida y vuelta en %v\n", i, tc.Round(time.Millisecond), time.Since(t0).Round(time.Millisecond))
		c.Close()
		if seg > 0 {
			time.Sleep(12 * time.Second)
		}
	}
}
