class PaginationService {
  static const List<int> defaultItemsPerPageOptions = [10, 20, 50, 100];

  static int calculateTotalPages(int totalItems, int itemsPerPage) {
    if (itemsPerPage <= 0) return 1;
    return (totalItems / itemsPerPage).ceil();
  }

  static List<T> getPageItems<T>(
    List<T> allItems,
    int currentPage,
    int itemsPerPage,
  ) {
    final startIndex = (currentPage - 1) * itemsPerPage;
    final endIndex = startIndex + itemsPerPage;

    if (startIndex >= allItems.length) {
      return [];
    }

    if (endIndex > allItems.length) {
      return allItems.sublist(startIndex);
    }

    return allItems.sublist(startIndex, endIndex);
  }

  static Map<String, dynamic> getPaginationInfo(
    int totalItems,
    int currentPage,
    int itemsPerPage,
  ) {
    final totalPages = calculateTotalPages(totalItems, itemsPerPage);
    final startIndex = (currentPage - 1) * itemsPerPage;
    final endIndex = (startIndex + itemsPerPage) > totalItems
        ? totalItems
        : startIndex + itemsPerPage;

    return {
      'totalItems': totalItems,
      'totalPages': totalPages,
      'currentPage': currentPage,
      'itemsPerPage': itemsPerPage,
      'startIndex': startIndex,
      'endIndex': endIndex,
      'hasNextPage': currentPage < totalPages,
      'hasPreviousPage': currentPage > 1,
    };
  }
}
