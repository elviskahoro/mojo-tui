package main

import (
	"encoding/hex"
	"fmt"
	"io"
	"net"
	"sort"
	"strconv"
	"strings"
	"time"

	"github.com/spf13/pflag"
)

// kindInfo describes how to define a flag of one built-in kind with a native
// default, and how to read it back through the typed getter.
type kindInfo struct {
	// define registers the flag. d is the native default (nil = Go zero value).
	define func(fs *pflag.FlagSet, name, short, usage string, d any, formats []string) *pflag.Flag
	// get calls the typed getter (nil for func/boolfunc, which have none).
	get func(fs *pflag.FlagSet, name string) (any, error)
}

func lk(fs *pflag.FlagSet, name string) *pflag.Flag { return fs.Lookup(name) }

func or[T any](d any) T {
	if d == nil {
		var z T
		return z
	}
	return d.(T)
}

var defaultTimeFormats = []string{time.RFC3339Nano, time.RFC1123Z}

// kinds maps every pflag Type() string of a built-in value to its definer.
var kinds = map[string]kindInfo{
	"bool": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.BoolP(n, s, or[bool](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetBool(n) }},
	"int": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.IntP(n, s, or[int](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetInt(n) }},
	"int8": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.Int8P(n, s, or[int8](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetInt8(n) }},
	"int16": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.Int16P(n, s, or[int16](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetInt16(n) }},
	"int32": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.Int32P(n, s, or[int32](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetInt32(n) }},
	"int64": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.Int64P(n, s, or[int64](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetInt64(n) }},
	"uint": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.UintP(n, s, or[uint](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetUint(n) }},
	"uint8": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.Uint8P(n, s, or[uint8](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetUint8(n) }},
	"uint16": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.Uint16P(n, s, or[uint16](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetUint16(n) }},
	"uint32": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.Uint32P(n, s, or[uint32](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetUint32(n) }},
	"uint64": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.Uint64P(n, s, or[uint64](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetUint64(n) }},
	"float32": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.Float32P(n, s, or[float32](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetFloat32(n) }},
	"float64": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.Float64P(n, s, or[float64](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetFloat64(n) }},
	"string": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.StringP(n, s, or[string](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetString(n) }},
	"count": {func(fs *pflag.FlagSet, n, s, u string, _ any, _ []string) *pflag.Flag {
		fs.CountP(n, s, u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetCount(n) }},
	"duration": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.DurationP(n, s, or[time.Duration](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetDuration(n) }},
	"ip": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.IPP(n, s, or[net.IP](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetIP(n) }},
	"ipMask": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.IPMaskP(n, s, or[net.IPMask](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetIPv4Mask(n) }},
	"ipNet": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.IPNetP(n, s, or[net.IPNet](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetIPNet(n) }},
	"bytesHex": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.BytesHexP(n, s, or[[]byte](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetBytesHex(n) }},
	"bytesBase64": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.BytesBase64P(n, s, or[[]byte](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetBytesBase64(n) }},
	"time": {func(fs *pflag.FlagSet, n, s, u string, d any, f []string) *pflag.Flag {
		if f == nil {
			f = defaultTimeFormats
		}
		fs.TimeP(n, s, or[time.Time](d), f, u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetTime(n) }},
	"boolSlice": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.BoolSliceP(n, s, or[[]bool](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetBoolSlice(n) }},
	"intSlice": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.IntSliceP(n, s, or[[]int](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetIntSlice(n) }},
	"int32Slice": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.Int32SliceP(n, s, or[[]int32](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetInt32Slice(n) }},
	"int64Slice": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.Int64SliceP(n, s, or[[]int64](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetInt64Slice(n) }},
	"uintSlice": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.UintSliceP(n, s, or[[]uint](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetUintSlice(n) }},
	"float32Slice": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.Float32SliceP(n, s, or[[]float32](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetFloat32Slice(n) }},
	"float64Slice": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.Float64SliceP(n, s, or[[]float64](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetFloat64Slice(n) }},
	"durationSlice": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.DurationSliceP(n, s, or[[]time.Duration](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetDurationSlice(n) }},
	"ipSlice": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.IPSliceP(n, s, or[[]net.IP](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetIPSlice(n) }},
	"ipNetSlice": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.IPNetSliceP(n, s, or[[]net.IPNet](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetIPNetSlice(n) }},
	"stringSlice": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.StringSliceP(n, s, or[[]string](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetStringSlice(n) }},
	"stringArray": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.StringArrayP(n, s, or[[]string](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetStringArray(n) }},
	"stringToString": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.StringToStringP(n, s, or[map[string]string](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetStringToString(n) }},
	"stringToInt": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.StringToIntP(n, s, or[map[string]int](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetStringToInt(n) }},
	"stringToInt64": {func(fs *pflag.FlagSet, n, s, u string, d any, _ []string) *pflag.Flag {
		fs.StringToInt64P(n, s, or[map[string]int64](d), u)
		return lk(fs, n)
	}, func(fs *pflag.FlagSet, n string) (any, error) { return fs.GetStringToInt64(n) }},
	// Callback kinds: the callback is installed by buildSet (it records calls).
	"func":     {nil, nil},
	"boolfunc": {nil, nil},
}

// kindOrder lists every built-in kind in a fixed order (pflag Type() strings).
var kindOrder = []string{
	"bool", "int", "int8", "int16", "int32", "int64",
	"uint", "uint8", "uint16", "uint32", "uint64",
	"float32", "float64", "string", "count", "duration",
	"ip", "ipMask", "ipNet", "bytesHex", "bytesBase64", "time",
	"func", "boolfunc",
	"boolSlice", "intSlice", "int32Slice", "int64Slice", "uintSlice",
	"float32Slice", "float64Slice", "durationSlice", "ipSlice", "ipNetSlice",
	"stringSlice", "stringArray", "stringToString", "stringToInt", "stringToInt64",
}

// nativeDefault turns default text into the native default value, by defining
// the flag on a temporary set with the Go zero value and calling Set(text) on
// it, then reading the result back through the getter (brief §5.1 step 2).
func nativeDefault(kind, text string, formats []string) any {
	ki := kinds[kind]
	if text == "" && (strings.HasSuffix(kind, "Slice") || kind == "stringArray" || strings.HasPrefix(kind, "stringTo")) {
		return nil // empty collection (Set("") fails for several of these kinds)
	}
	tmp := pflag.NewFlagSet("tmp", pflag.ContinueOnError)
	tmp.SetOutput(io.Discard)
	ki.define(tmp, "x", "", "", nil, formats)
	if err := tmp.Set("x", text); err != nil {
		panic(fmt.Sprintf("fixture bug: default %q for kind %s: %v", text, kind, err))
	}
	v, err := ki.get(tmp, "x")
	if err != nil {
		panic(fmt.Sprintf("fixture bug: getter for kind %s: %v", kind, err))
	}
	return v
}

// encodeNative renders a getter result as JSON-friendly data. Every number is a
// decimal string so 64-bit values survive any JSON parser:
// ints/uints decimal, floats strconv 'g' -1 at their bit size, durations as
// nanoseconds, IPs / masks / networks via String(), bytes as lowercase hex,
// time as RFC3339Nano ("" for zero), slices as lists, maps as objects.
func encodeNative(v any) any {
	switch x := v.(type) {
	case bool:
		return x
	case string:
		return x
	case int:
		return strconv.FormatInt(int64(x), 10)
	case int8:
		return strconv.FormatInt(int64(x), 10)
	case int16:
		return strconv.FormatInt(int64(x), 10)
	case int32:
		return strconv.FormatInt(int64(x), 10)
	case int64:
		return strconv.FormatInt(x, 10)
	case uint:
		return strconv.FormatUint(uint64(x), 10)
	case uint8:
		return strconv.FormatUint(uint64(x), 10)
	case uint16:
		return strconv.FormatUint(uint64(x), 10)
	case uint32:
		return strconv.FormatUint(uint64(x), 10)
	case uint64:
		return strconv.FormatUint(x, 10)
	case float32:
		return strconv.FormatFloat(float64(x), 'g', -1, 32)
	case float64:
		return strconv.FormatFloat(x, 'g', -1, 64)
	case time.Duration:
		return strconv.FormatInt(int64(x), 10)
	case net.IP:
		return x.String()
	case net.IPMask:
		return x.String()
	case net.IPNet:
		return x.String()
	case []byte:
		return hex.EncodeToString(x)
	case time.Time:
		if x.IsZero() {
			return ""
		}
		return x.Format(time.RFC3339Nano)
	case []bool:
		return encList(x)
	case []int:
		return encList(x)
	case []int32:
		return encList(x)
	case []int64:
		return encList(x)
	case []uint:
		return encList(x)
	case []float32:
		return encList(x)
	case []float64:
		return encList(x)
	case []time.Duration:
		return encList(x)
	case []net.IP:
		return encList(x)
	case []net.IPNet:
		return encList(x)
	case []string:
		return encList(x)
	case map[string]string:
		return encMap(x)
	case map[string]int:
		return encMap(x)
	case map[string]int64:
		return encMap(x)
	}
	panic(fmt.Sprintf("encodeNative: unhandled %T", v))
}

func encList[T any](xs []T) []any {
	out := make([]any, 0, len(xs))
	for _, x := range xs {
		out = append(out, encodeNative(x))
	}
	return out
}

func encMap[T any](m map[string]T) map[string]any {
	out := make(map[string]any, len(m))
	for k, v := range m {
		out[k] = encodeNative(v)
	}
	return out
}

// valueString returns flag.Value.String(), except for stringToInt and
// stringToInt64 holding more than one key: upstream's order is Go map order
// (random). Those are rendered with sorted keys, the fixed behaviour required
// by FLG-225 (a Deviation); callers tag such files DEVIATION.
func valueString(f *pflag.Flag) (string, bool) {
	s := f.Value.String()
	t := f.Value.Type()
	if (t == "stringToInt" || t == "stringToInt64") && strings.Count(s, "=") > 1 {
		return sortedPairs(s), true
	}
	return s, false
}

func sortedPairs(s string) string {
	inner := strings.TrimSuffix(strings.TrimPrefix(s, "["), "]")
	parts := strings.Split(inner, ",")
	key := func(p string) string { k, _, _ := strings.Cut(p, "="); return k }
	sort.SliceStable(parts, func(i, j int) bool { return key(parts[i]) < key(parts[j]) })
	return "[" + strings.Join(parts, ",") + "]"
}
