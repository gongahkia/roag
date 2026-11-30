class ProfileTiming {
  int calls = 0, totalUs = 0, maxUs = 0, lastUs = 0;
  void record(int microseconds) {
    calls++;
    totalUs += microseconds;
    lastUs = microseconds;
    if (microseconds > maxUs) maxUs = microseconds;
  }

  Map<String, int> toJson() => {
    'calls': calls,
    'totalUs': totalUs,
    'maxUs': maxUs,
    'lastUs': lastUs,
  };
}
