import 'package:flutter/material.dart';
import '../constants/app_constants.dart';

class PaginationWidget extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final int totalItems;
  final int itemsPerPage;
  final List<int> itemsPerPageOptions;
  final Function(int) onPageChanged;
  final Function(int) onItemsPerPageChanged;
  final bool isLoading;

  const PaginationWidget({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.totalItems,
    required this.itemsPerPage,
    required this.itemsPerPageOptions,
    required this.onPageChanged,
    required this.onItemsPerPageChanged,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    if (totalPages <= 1 && totalItems <= itemsPerPage) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingMedium),
      decoration: BoxDecoration(
        color: AppConstants.surfaceColor,
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        border: Border.all(color: AppConstants.textLight.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // ข้อมูลการแสดงผล
          Row(
            children: [
              Text(
                'แสดง ${_getStartIndex() + 1}-${_getEndIndex()} จาก $totalItems รายการ',
                style: TextStyle(
                  color: AppConstants.textSecondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(width: AppConstants.paddingMedium),
              // Dropdown สำหรับเลือกจำนวนรายการต่อหน้า
              Row(
                children: [
                  Text(
                    'แสดง: ',
                    style: TextStyle(
                      color: AppConstants.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.paddingSmall,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: AppConstants.textLight.withOpacity(0.3),
                      ),
                      borderRadius: BorderRadius.circular(
                        AppConstants.borderRadiusSmall,
                      ),
                    ),
                    child: DropdownButton<int>(
                      value: itemsPerPage,
                      underline: const SizedBox.shrink(),
                      items: itemsPerPageOptions.map((int value) {
                        return DropdownMenuItem<int>(
                          value: value,
                          child: Text('$value'),
                        );
                      }).toList(),
                      onChanged: isLoading
                          ? null
                          : (int? newValue) {
                              if (newValue != null) {
                                onItemsPerPageChanged(newValue);
                              }
                            },
                    ),
                  ),
                ],
              ),
            ],
          ),
          // ปุ่มนำทางหน้า
          Row(
            children: [
              // ปุ่มไปหน้าแรก
              IconButton(
                onPressed: isLoading || currentPage <= 1
                    ? null
                    : () => onPageChanged(1),
                icon: const Icon(Icons.first_page),
                tooltip: 'หน้าแรก',
              ),
              // ปุ่มหน้าก่อนหน้า
              IconButton(
                onPressed: isLoading || currentPage <= 1
                    ? null
                    : () => onPageChanged(currentPage - 1),
                icon: const Icon(Icons.chevron_left),
                tooltip: 'หน้าก่อนหน้า',
              ),
              // แสดงหมายเลขหน้า
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.paddingMedium,
                ),
                child: Text(
                  'หน้า $currentPage จาก $totalPages',
                  style: TextStyle(
                    color: AppConstants.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              // ปุ่มหน้าถัดไป
              IconButton(
                onPressed: isLoading || currentPage >= totalPages
                    ? null
                    : () => onPageChanged(currentPage + 1),
                icon: const Icon(Icons.chevron_right),
                tooltip: 'หน้าถัดไป',
              ),
              // ปุ่มไปหน้าสุดท้าย
              IconButton(
                onPressed: isLoading || currentPage >= totalPages
                    ? null
                    : () => onPageChanged(totalPages),
                icon: const Icon(Icons.last_page),
                tooltip: 'หน้าสุดท้าย',
              ),
            ],
          ),
        ],
      ),
    );
  }

  int _getStartIndex() {
    return (currentPage - 1) * itemsPerPage;
  }

  int _getEndIndex() {
    final end = currentPage * itemsPerPage;
    return end > totalItems ? totalItems : end;
  }
}
