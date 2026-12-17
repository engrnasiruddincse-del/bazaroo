import '../../../core/errors/app_failure.dart';
import '../../../core/storage/local_storage.dart';
import '../../mock_data/mock_jobs.dart';
import '../../models/job.dart';
import '../interfaces/job_repository.dart';

class MockJobRepository implements JobRepository {
  MockJobRepository(this._storage);
  final LocalStorage _storage;

  List<Job> _read() {
    final raw = _storage.getJson(LocalStorage.kJobs);
    if (raw is! List) return seedJobs();
    final samples = {for (final j in seedJobs()) j.id: j};
    return [
      for (final e in raw)
        if (Job.fromJson(Map<String, dynamic>.from(e as Map)) case final j)
          // Samples saved by an older version have no place on the map.
          j.status == JobStatus.open && j.pickupAt == null
              ? samples[j.id] ?? j
              : j,
    ];
  }

  Future<void> _write(List<Job> jobs) => _storage.setJson(
      LocalStorage.kJobs, jobs.map((j) => j.toJson()).toList());

  @override
  Future<List<Job>> fetchJobs() async {
    await Future.delayed(const Duration(milliseconds: 250));
    return _read()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<Job> createJob(Job job) async {
    await Future.delayed(const Duration(milliseconds: 300));
    await _write([job, ..._read()]);
    return job;
  }

  @override
  Future<Job> updateJob(Job job) async {
    final jobs = _read();
    final i = jobs.indexWhere((j) => j.id == job.id);
    if (i < 0) throw const AppFailure('কাজটি খুঁজে পাওয়া যায়নি।');
    jobs[i] = job;
    await _write(jobs);
    return job;
  }
}
