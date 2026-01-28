import 'package:flutter/material.dart';
import '../services/db_helper.dart';
import '../services/sync_service.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  final _db = DBHelper();

  DateTime? _startDate;
  DateTime? _endDate;
  String? _zone;
  String? _barangay;
  String? _status;
  String? _syncStatus;
  String? _inspector;

  List<String> _zones = [];
  List<String> _barangays = [];
  List<String> _statuses = [];
  List<String> _inspectors = [];

  List<Map<String, dynamic>> _reports = [];
  Map<String, int> _summary = {
    'total': 0,
    'synced': 0,
    'unsynced': 0,
    'with_photo': 0,
  };

  bool _loading = false;
  DateTime? _lastUpdated;
  int _unsyncedImageCount = 0;
  bool _syncingImages = false;
  bool _resyncingData = false;

  @override
  void initState() {
    super.initState();
    _loadFilters();
    _loadReports();
  }

  Future<void> _loadFilters() async {
    final zones = await _db.getDistinctZones();
    final barangays = await _db.getDistinctBarangays();
    final statuses = await _db.getDistinctStatuses();
    final inspectors = await _db.getDistinctInspectors();
    if (!mounted) return;
    setState(() {
      _zones = zones;
      _barangays = barangays;
      _statuses = statuses;
      _inspectors = inspectors;
    });
  }

  Future<void> _loadReports() async {
    setState(() => _loading = true);
    try {
      final results = await _db.getInspectionReports(
        startDate: _startDate,
        endDate: _endDate,
        zone: _zone,
        barangay: _barangay,
        status: _status,
        syncStatus: _syncStatus,
        inspectorEmail: _inspector,
      );
      final summary = await _db.getInspectionReportSummary(
        startDate: _startDate,
        endDate: _endDate,
        zone: _zone,
        barangay: _barangay,
        status: _status,
        inspectorEmail: _inspector,
      );
      final unsyncedImageCount = await _db.getUnsyncedImageCount();

      if (!mounted) return;
      setState(() {
        _reports = results;
        _summary = summary;
        _unsyncedImageCount = unsyncedImageCount;
        _lastUpdated = DateTime.now();
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1),
      initialDateRange: _startDate != null && _endDate != null
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
    );

    if (range == null) return;
    setState(() {
      _startDate = DateTime(range.start.year, range.start.month, range.start.day);
      _endDate =
          DateTime(range.end.year, range.end.month, range.end.day, 23, 59, 59);
    });
    await _loadReports();
  }

  void _clearFilters() {
    setState(() {
      _startDate = null;
      _endDate = null;
      _zone = null;
      _barangay = null;
      _status = null;
      _syncStatus = null;
      _inspector = null;
    });
    _loadReports();
  }

  String _formatDateTime(String? value) {
    if (value == null || value.isEmpty) return '—';
    final dt = DateTime.tryParse(value);
    if (dt == null) return value;
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $h:$min';
  }

  String _dateRangeLabel() {
    if (_startDate == null || _endDate == null) return 'All dates';
    final s =
        '${_startDate!.year}-${_startDate!.month.toString().padLeft(2, '0')}-${_startDate!.day.toString().padLeft(2, '0')}';
    final e =
        '${_endDate!.year}-${_endDate!.month.toString().padLeft(2, '0')}-${_endDate!.day.toString().padLeft(2, '0')}';
    return '$s to $e';
  }

  void _showDetails(Map<String, dynamic> row) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Inspection Details',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              _detailRow('Account', row['account_no']?.toString() ?? '—'),
              _detailRow('Name', row['name']?.toString() ?? '—'),
              _detailRow('Address', row['address']?.toString() ?? '—'),
              _detailRow('Zone', row['zone']?.toString() ?? '—'),
              _detailRow('Barangay', row['barangay']?.toString() ?? '—'),
              _detailRow('Status', row['status']?.toString() ?? '—'),
              const Divider(height: 24),
              _detailRow('Meter Serial', row['meter_serial']?.toString() ?? '—'),
              _detailRow('Brand', row['meter_brand']?.toString() ?? '—'),
              _detailRow('Type', row['meter_type']?.toString() ?? '—'),
              _detailRow('Form', row['meter_form']?.toString() ?? '—'),
              _detailRow('Wire', row['wire']?.toString() ?? '—'),
              _detailRow('Class', row['meter_class']?.toString() ?? '—'),
              const Divider(height: 24),
              _detailRow('Reference', row['reference_no']?.toString() ?? '—'),
              _detailRow('Inspector', row['device_id']?.toString() ?? '—'),
              _detailRow('Created At', _formatDateTime(row['created_at'])),
              _detailRow(
                  'Synced', (row['synced'] == 1) ? 'Yes' : 'No'),
              _detailRow(
                'Image Synced',
                (row['image_synced'] == 1) ? 'Yes' : 'No',
              ),
              _detailRow(
                'Photo',
                (row['image_path']?.toString().isNotEmpty ?? false)
                    ? 'Available'
                    : 'None',
              ),
              _detailRow('Remarks', row['remarks']?.toString() ?? '—'),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadReports,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            _buildFilterCard(),
            const SizedBox(height: 12),
            _buildSummaryGrid(),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _syncingImages ? null : _retryPendingImages,
              icon: _syncingImages
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync),
              label: const Text('Retry Image Uploads'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _resyncingData ? null : _resyncInspectionData,
              icon: _resyncingData
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_upload),
              label: const Text('Resync Inspection Data'),
            ),
            if (_unsyncedImageCount > 0) ...[
              const SizedBox(height: 10),
              Card(
                color: Colors.orange.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(Icons.cloud_off, color: Colors.orange.shade700),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '$_unsyncedImageCount image(s) not yet synced. Run Sync to retry.',
                          style: TextStyle(color: Colors.orange.shade900),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            if (_lastUpdated != null)
              Text(
                'Last updated: ${_formatDateTime(_lastUpdated!.toIso8601String())}',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
            const SizedBox(height: 12),
            _buildReportList(),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterCard() {
    return Card(
      child: ExpansionTile(
        title: const Text('Filters'),
        subtitle: Text(_dateRangeLabel()),
        childrenPadding: const EdgeInsets.all(12),
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _zone,
                  decoration: const InputDecoration(
                    labelText: 'Zone',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All')),
                    ..._zones.map(
                      (z) => DropdownMenuItem(value: z, child: Text(z)),
                    ),
                  ],
                  onChanged: (v) => setState(() => _zone = v),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _barangay,
                  decoration: const InputDecoration(
                    labelText: 'Barangay',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All')),
                    ..._barangays.map(
                      (b) => DropdownMenuItem(value: b, child: Text(b)),
                    ),
                  ],
                  onChanged: (v) => setState(() => _barangay = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _status,
                  decoration: const InputDecoration(
                    labelText: 'Status',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All')),
                    ..._statuses.map(
                      (s) => DropdownMenuItem(value: s, child: Text(s)),
                    ),
                  ],
                  onChanged: (v) => setState(() => _status = v),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _syncStatus,
                  decoration: const InputDecoration(
                    labelText: 'Sync Status',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('All')),
                    DropdownMenuItem(value: 'synced', child: Text('Synced')),
                    DropdownMenuItem(value: 'unsynced', child: Text('Unsynced')),
                  ],
                  onChanged: (v) => setState(() => _syncStatus = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: _inspector,
            decoration: const InputDecoration(
              labelText: 'Inspector',
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('All')),
              ..._inspectors.map(
                (i) => DropdownMenuItem(value: i, child: Text(i)),
              ),
            ],
            onChanged: (v) => setState(() => _inspector = v),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickDateRange,
                  icon: const Icon(Icons.date_range),
                  label: const Text('Date Range'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: _loadReports,
                  child: const Text('Apply'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextButton(
                  onPressed: _clearFilters,
                  child: const Text('Clear'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryGrid() {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 2.1,
      children: [
        _summaryCard('Total', _summary['total'] ?? 0, Icons.list_alt),
        _summaryCard('Synced', _summary['synced'] ?? 0, Icons.cloud_done),
        _summaryCard('Unsynced', _summary['unsynced'] ?? 0, Icons.cloud_off),
        _summaryCard('With Photo', _summary['with_photo'] ?? 0, Icons.photo),
      ],
    );
  }

  Widget _summaryCard(String label, int value, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(icon, size: 28, color: Colors.blue.shade700),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value.toString(),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(label, style: TextStyle(color: Colors.grey.shade700)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportList() {
    if (_loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_reports.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: Text('No inspections found.')),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _reports.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final row = _reports[index];
        final synced = row['synced'] == 1;
        final hasPhoto =
            row['image_path'] != null && row['image_path'].toString().isNotEmpty;
        final imageSynced = row['image_synced'] == 1;
        final title = row['account_no']?.toString() ?? '—';
        final name = row['name']?.toString() ?? '—';
        final createdAt = _formatDateTime(row['created_at']);
        final inspector = row['device_id']?.toString() ?? '—';

        return Card(
          child: ListTile(
            onTap: () => _showDetails(row),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(name),
                const SizedBox(height: 4),
                Text('Meter: ${row['meter_serial'] ?? '—'}'),
                Text('Inspector: $inspector'),
                Text('Created: $createdAt'),
                if (hasPhoto && !imageSynced)
                  Text(
                    'Image pending sync',
                    style: TextStyle(
                      color: Colors.orange.shade800,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  synced ? Icons.cloud_done : Icons.cloud_off,
                  color: synced ? Colors.green : Colors.orange,
                ),
                const SizedBox(height: 6),
                if (hasPhoto) ...[
                  Icon(
                    imageSynced ? Icons.photo : Icons.photo_outlined,
                    size: 18,
                    color: imageSynced ? Colors.blueGrey : Colors.orange,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _retryPendingImages() async {
    setState(() => _syncingImages = true);
    try {
      final result = await SyncService.syncPendingImages();
      if (!mounted) return;
      await _loadReports();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.hasWork
                ? 'Images uploaded: ${result.imagesUploaded}, failed: ${result.imagesFailed}'
                : 'No pending images to upload',
          ),
        ),
      );
      if (result.imagesFailed > 0 && result.firstError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Image upload error: ${result.firstError}'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Image upload failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _syncingImages = false);
      }
    }
  }

  Future<void> _resyncInspectionData() async {
    setState(() => _resyncingData = true);
    try {
      final count = await SyncService.resyncInspectionData();
      if (!mounted) return;
      await _loadReports();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            count > 0
                ? 'Resynced $count inspection(s)'
                : 'No inspection data to resync',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Resync failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _resyncingData = false);
      }
    }
  }
}
