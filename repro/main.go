// Repro: go-gemara drops an explicit `steps-executed: 0` on load -> write,
// so a "Not Run" assessment (0 steps executed) becomes indistinguishable from
// an "Unknown" one (count not recorded).
package main

import (
	"context"
	"fmt"
	"os"
	"path/filepath"

	gemara "github.com/gemaraproj/go-gemara"
	"github.com/gemaraproj/go-gemara/fetcher"
	"gopkg.in/yaml.v3"
)

func main() {
	p, _ := filepath.Abs(os.Args[1])
	log, err := gemara.Load[gemara.EvaluationLog](context.Background(), &fetcher.File{}, p)
	if err != nil {
		panic(err)
	}
	out, _ := yaml.Marshal(log)
	var back map[string]any
	_ = yaml.Unmarshal(out, &back)
	for _, ev := range back["evaluations"].([]any) {
		for _, a := range ev.(map[string]any)["assessment-logs"].([]any) {
			m := a.(map[string]any)
			v, ok := m["steps-executed"]
			fmt.Printf("  %-14s %-15v steps-executed: %v\n", m["requirement"].(map[string]any)["entry-id"], m["result"], map[bool]any{true: v, false: "<absent>"}[ok])
		}
	}
}
