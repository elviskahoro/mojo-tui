"""tui.huh.results: the form results map (FORM-012..014).

Values are typed; a key holds one value of one type, later stores overwrite
earlier ones even across types, and the empty key is a normal key.
"""

comptime RES_STRING = 1
comptime RES_INT = 2
comptime RES_BOOL = 3
comptime RES_STRINGS = 4


struct Results(Copyable, Movable):
    var kinds: Dict[String, Int]
    var strs: Dict[String, String]
    var ints: Dict[String, Int]
    var bools: Dict[String, Bool]
    var lists: Dict[String, List[String]]

    def __init__(out self):
        self.kinds = Dict[String, Int]()
        self.strs = Dict[String, String]()
        self.ints = Dict[String, Int]()
        self.bools = Dict[String, Bool]()
        self.lists = Dict[String, List[String]]()

    def _clear(mut self, key: String):
        if key in self.kinds:
            _ = self.strs.pop(key, String())
            _ = self.ints.pop(key, 0)
            _ = self.bools.pop(key, False)
            _ = self.lists.pop(key, List[String]())

    def set_string(mut self, key: String, v: String):
        self._clear(key)
        self.kinds[key] = RES_STRING
        self.strs[key] = v

    def set_int(mut self, key: String, v: Int):
        self._clear(key)
        self.kinds[key] = RES_INT
        self.ints[key] = v

    def set_bool(mut self, key: String, v: Bool):
        self._clear(key)
        self.kinds[key] = RES_BOOL
        self.bools[key] = v

    def set_strings(mut self, key: String, v: List[String]):
        self._clear(key)
        self.kinds[key] = RES_STRINGS
        self.lists[key] = v.copy()

    def has(self, key: String) -> Bool:
        return key in self.kinds

    def kind(self, key: String) -> Int:
        """0 when missing."""
        return self.kinds.get(key, 0)

    def get_string(self, key: String) -> String:
        if self.kind(key) == RES_STRING:
            return self.strs.get(key, String())
        return String()

    def get_int(self, key: String) -> Int:
        if self.kind(key) == RES_INT:
            return self.ints.get(key, 0)
        return 0

    def get_bool(self, key: String) -> Bool:
        if self.kind(key) == RES_BOOL:
            return self.bools.get(key, False)
        return False

    def get_strings(self, key: String) -> List[String]:
        if self.kind(key) == RES_STRINGS:
            return self.lists.get(key, List[String]())
        return List[String]()
