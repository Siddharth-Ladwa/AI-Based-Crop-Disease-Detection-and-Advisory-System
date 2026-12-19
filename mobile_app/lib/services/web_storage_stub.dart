final Map<String, String> _memoryFallback = {};

String? storageRead(String key) => _memoryFallback[key];
void storageWrite(String key, String value) => _memoryFallback[key] = value;
void storageRemove(String key) => _memoryFallback.remove(key);
