"""LRU memoization cache for expensive computations."""

from std.collections import List, Optional


struct LRUCache:
    """Simple LRU cache for memoization."""
    var max_size: Int
    var cache: List[Tuple[String, String]]
    
    def __init__(out self, max_size: Int = 128):
        self.max_size = max_size
        self.cache = List[Tuple[String, String]]()
    
    def get(self, key: String) -> Optional[String]:
        """Get a value from the cache."""
        for item in self.cache:
            if item[0] == key:
                return item[1]
        return None
    
    def put(mut self, key: String, value: String):
        """Put a value into the cache."""
        # Simple implementation: just append (no eviction yet)
        self.cache.append((key, value))
        if len(self.cache) > self.max_size:
            # Remove oldest item
            _ = self.cache.pop(0)
