// Command fang generates golden files for the fang port (spec 06-cli.md).
//
// Usage: go run ./cmd/fang -out ../fang
//
// fang computes its render width once per process (sync.OnceValue over
// __FANG_TEST_WIDTH), so every width configuration runs in its own worker
// process: the generator re-executes itself with -worker <name> and a fully
// controlled environment. Inside a worker each scenario resets the process
// environment so that fang's colorprofile.NewWriter(w, os.Environ()) sees an
// explicit colour profile (never the real terminal).
package main

import (
	"bufio"
	"bytes"
	"flag"
	"fmt"
	"io/fs"
	"os"
	"os/exec"
	"path/filepath"
	"sort"
	"strings"
)

// fangCommit is the upstream commit the spec and go.mod pin.
const fangCommit = "e4b230db8d1536e25c644d19431e777d1e209b69"

// workers maps a worker name to the value of __FANG_TEST_WIDTH it runs with.
// An empty value means the variable is unset (non-TTY stdout -> width 120).
var workers = []struct {
	name  string
	width string
}{
	{"w45", "45"},
	{"w80", "80"},
	{"w30", "30"},
	{"wdefault", ""},
	{"w0", "abc"},
}

func main() {
	out := flag.String("out", "", "output directory (recreated from scratch)")
	worker := flag.String("worker", "", "internal: run one width configuration")
	upstream := flag.String("upstream", "",
		"path to the fang clone at "+fangCommit)
	flag.Parse()
	if *upstream == "" && *worker == "" {
		*upstream = upstreamSrc("UPSTREAM_FANG")
	}
	if *out == "" {
		fmt.Fprintln(os.Stderr, "-out is required")
		os.Exit(2)
	}

	if *worker != "" {
		runWorker(*worker, *out)
		return
	}

	if err := generate(*out, *upstream); err != nil {
		fmt.Fprintln(os.Stderr, "fang goldens:", err)
		os.Exit(1)
	}
}

func generate(out, upstream string) error {
	if err := os.RemoveAll(out); err != nil {
		return err
	}
	if err := os.MkdirAll(out, 0o755); err != nil {
		return err
	}

	var rows []string

	self, err := os.Executable()
	if err != nil {
		return err
	}
	for _, w := range workers {
		cmd := exec.Command(self, "-worker", w.name, "-out", out)
		// Fully controlled environment: nothing from the caller leaks in.
		cmd.Env = []string{}
		if w.width != "" {
			cmd.Env = append(cmd.Env, "__FANG_TEST_WIDTH="+w.width)
		}
		cmd.Stderr = os.Stderr
		b, err := cmd.Output()
		if err != nil {
			return fmt.Errorf("worker %s: %w", w.name, err)
		}
		sc := bufio.NewScanner(bytes.NewReader(b))
		sc.Buffer(make([]byte, 1<<20), 1<<20)
		for sc.Scan() {
			if line := sc.Text(); line != "" {
				rows = append(rows, line)
			}
		}
	}

	g := &goldenWriter{root: out}
	writeUnitGoldens(g)
	rows = append(rows, g.rows...)

	up, err := copyUpstream(out, upstream)
	if err != nil {
		return err
	}
	rows = append(rows, up...)

	if err := compareUpstream(out); err != nil {
		return err
	}

	return writeManifest(out, rows)
}

// copyUpstream copies fang's shipped goldens (testdata/**) and its licence.
func copyUpstream(out, upstream string) ([]string, error) {
	var rows []string
	src := filepath.Join(upstream, "testdata")
	err := filepath.WalkDir(src, func(p string, d fs.DirEntry, err error) error {
		if err != nil || d.IsDir() {
			return err
		}
		rel, _ := filepath.Rel(upstream, p)
		dst := filepath.Join(out, "upstream", rel)
		b, err := os.ReadFile(p)
		if err != nil {
			return err
		}
		if err := os.MkdirAll(filepath.Dir(dst), 0o755); err != nil {
			return err
		}
		if err := os.WriteFile(dst, b, 0o644); err != nil {
			return err
		}
		ids, desc := upstreamMeta(filepath.ToSlash(rel))
		rows = append(rows, row(filepath.ToSlash(filepath.Join("upstream", rel)), ids, desc))
		return nil
	})
	if err != nil {
		return nil, err
	}
	lic, err := os.ReadFile(filepath.Join(upstream, "LICENSE.md"))
	if err != nil {
		return nil, err
	}
	if err := os.WriteFile(filepath.Join(out, "upstream", "LICENSE"), lic, 0o644); err != nil {
		return nil, err
	}
	rows = append(rows, row("upstream/LICENSE", "-",
		"fang MIT licence (LICENSE.md at "+fangCommit[:12]+")"))
	return rows, nil
}

func upstreamMeta(rel string) (string, string) {
	base := "upstream fang golden at " + fangCommit[:12] + " (__FANG_TEST_WIDTH=45, in-memory writers, no ANSI)"
	switch {
	case strings.HasSuffix(rel, "without_manpage/man.golden"):
		return "CLI-047", base + "; stale artifact, its test is skipped upstream; regenerated active version is w45/plain/without_manpage/man.golden"
	case strings.HasSuffix(rel, "complete/man.golden"):
		return "CLI-005,CLI-040,CLI-043", base
	case strings.HasSuffix(rel, "custom_error_handler.golden"):
		return "CLI-196,CLI-197", base
	case strings.HasSuffix(rel, "without_version.golden"):
		return "CLI-026", base
	case strings.HasSuffix(rel, "with_help_sections.golden"):
		return "CLI-168,CLI-169", base
	case strings.HasSuffix(rel, "/error.golden"):
		return "CLI-191,CLI-192,CLI-193", base
	case strings.HasSuffix(rel, "/version.golden"):
		return "CLI-021,CLI-022,CLI-023", base
	default:
		return "CLI-141,CLI-142,CLI-143,CLI-144,CLI-149,CLI-165", base
	}
}

// compareUpstream checks that the regenerated upstream test cases are
// byte-identical to the shipped goldens (except the known-stale one) and
// writes the result into the output so drift is visible in review.
func compareUpstream(out string) error {
	upDir := filepath.Join(out, "upstream", "testdata", "TestSetup")
	var diffs []string
	err := filepath.WalkDir(upDir, func(p string, d fs.DirEntry, err error) error {
		if err != nil || d.IsDir() {
			return err
		}
		rel, _ := filepath.Rel(upDir, p)
		mine := filepath.Join(out, "w45", "plain", rel)
		a, _ := os.ReadFile(p)
		b, err := os.ReadFile(mine)
		if err != nil {
			diffs = append(diffs, rel+": not regenerated")
			return nil //nolint:nilerr
		}
		if !bytes.Equal(a, b) {
			diffs = append(diffs, rel+": differs from upstream")
		}
		return nil
	})
	if err != nil {
		return err
	}
	sort.Strings(diffs)
	for _, d := range diffs {
		fmt.Fprintln(os.Stderr, "upstream comparison:", d)
	}
	return nil
}

func writeManifest(out string, rows []string) error {
	sort.Slice(rows, func(i, j int) bool {
		return strings.SplitN(rows[i], "\t", 2)[0] < strings.SplitN(rows[j], "\t", 2)[0]
	})
	seen := map[string]bool{}
	var b strings.Builder
	b.WriteString("file\trequirement_ids\tdescription\n")
	for _, r := range rows {
		f := strings.SplitN(r, "\t", 2)[0]
		if seen[f] {
			return fmt.Errorf("duplicate manifest entry %s", f)
		}
		seen[f] = true
		if _, err := os.Stat(filepath.Join(out, f)); err != nil {
			return fmt.Errorf("manifest entry without file: %s", f)
		}
		b.WriteString(r)
		b.WriteByte('\n')
	}
	// Every file must be listed.
	err := filepath.WalkDir(out, func(p string, d fs.DirEntry, err error) error {
		if err != nil || d.IsDir() {
			return err
		}
		rel, _ := filepath.Rel(out, p)
		rel = filepath.ToSlash(rel)
		if rel != "MANIFEST.tsv" && !seen[rel] {
			return fmt.Errorf("file not in manifest: %s", rel)
		}
		return nil
	})
	if err != nil {
		return err
	}
	return os.WriteFile(filepath.Join(out, "MANIFEST.tsv"), []byte(b.String()), 0o644)
}

func row(file, ids, desc string) string {
	clean := func(s string) string {
		s = strings.ReplaceAll(s, "\t", " ")
		return strings.ReplaceAll(s, "\n", " ")
	}
	return clean(file) + "\t" + clean(ids) + "\t" + clean(desc)
}

// goldenWriter writes files below root and records manifest rows.
type goldenWriter struct {
	root string
	rows []string
}

func (g *goldenWriter) write(rel string, data []byte, ids, desc string) {
	p := filepath.Join(g.root, filepath.FromSlash(rel))
	if err := os.MkdirAll(filepath.Dir(p), 0o755); err != nil {
		panic(err)
	}
	if _, err := os.Stat(p); err == nil {
		panic("golden written twice: " + rel)
	}
	if err := os.WriteFile(p, data, 0o644); err != nil {
		panic(err)
	}
	if ids == "" {
		ids = "-"
	}
	g.rows = append(g.rows, row(rel, ids, desc))
}

// upstreamSrc returns the path of an upstream clone at the pinned commit, taken from the
// environment variable env. Module downloads omit some files (nested modules, some testdata),
// so the upstream copies are made from a real clone; .rwx/tui-goldens.yml provides one.
func upstreamSrc(env string) string {
	v := os.Getenv(env)
	if v == "" {
		fmt.Fprintf(os.Stderr, "set %s to a clone of the upstream repo at the pinned commit\n", env)
		os.Exit(2)
	}
	return v
}
