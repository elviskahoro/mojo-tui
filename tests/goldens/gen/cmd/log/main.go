// Command log generates golden files for spec/05-log.md (LOG-*) from
// charm.land/log/v2 at the version pinned in go.mod.
//
// Every logger gets a fixed TimeFunction (time.Now is never observed), a
// fixed CallerFormatter ("file.go:1") and an explicit colour profile set with
// SetColorProfile right after construction (never environment detection).
//
// Usage: go run ./cmd/log -out ../log
package main

import (
	"flag"
	"os"
	"time"

	"charm.land/log/v2"
	"github.com/charmbracelet/colorprofile"
)

// fixedTime is the clock used by every logger (via TimeFunction).
var fixedTime = time.Date(2023, time.September, 14, 13, 45, 30, 123456789, time.UTC)

func fixedClock(time.Time) time.Time { return fixedTime }

// zeroTime mirrors upstream's _zeroTime test helper: year 2 ("0002/01/01 00:00:00").
func zeroTime(time.Time) time.Time { return time.Time{}.AddDate(1, 0, 0) }

func fixedCaller(string, int, string) string { return "file.go:1" }

type namedProfile struct {
	name string
	p    colorprofile.Profile
}

var (
	pNoTTY     = namedProfile{"notty", colorprofile.NoTTY}
	pASCII     = namedProfile{"ascii", colorprofile.ASCII}
	pANSI      = namedProfile{"ansi", colorprofile.ANSI}
	pANSI256   = namedProfile{"ansi256", colorprofile.ANSI256}
	pTrueColor = namedProfile{"truecolor", colorprofile.TrueColor}
)

// matrixProfiles is the spec 5.1 matrix: {plain, ANSI256, TrueColor}.
var matrixProfiles = []namedProfile{pNoTTY, pANSI256, pTrueColor}

// allProfiles is used for the styled text cases under profiles/.
var allProfiles = []namedProfile{pNoTTY, pASCII, pANSI, pANSI256, pTrueColor}

type namedFormatter struct {
	name string
	f    log.Formatter
}

var formatters = []namedFormatter{
	{"text", log.TextFormatter},
	{"json", log.JSONFormatter},
	{"logfmt", log.LogfmtFormatter},
}

func main() {
	out := flag.String("out", "../log", "output directory (recreated from scratch)")
	child := flag.String("fatal-child", "", "internal: run one fatal scenario and exit")
	flag.Parse()
	if *child != "" {
		runFatalChild(*child)
		os.Exit(3) // unreachable if Fatal exits
	}

	genRecords()
	genProfiles()
	genStyles()
	genSubLoggers()
	genLevels()
	genCallers()
	genTimeLayouts()
	genStdLog()
	genSlog()
	genGlobal()
	genFatal()

	writeAll(*out)
}
