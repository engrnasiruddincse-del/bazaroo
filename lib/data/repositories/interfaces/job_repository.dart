import '../../models/job.dart';

abstract class JobRepository {
  /// Jobs open to riders and drivers, plus those the current user requested,
  /// sells for or works on.
  Future<List<Job>> fetchJobs();
  Future<Job> createJob(Job job);
  Future<Job> updateJob(Job job);
}
