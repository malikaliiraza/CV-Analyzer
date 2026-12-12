/// Data model for a CV being built in the Build CV tab.
///
/// A draft is plain JSON-serialisable data. Drafts and the autosaved
/// in-progress draft live in a local database on the device
/// (SharedPreferences JSON) — there is deliberately no cloud API or
/// database: CVs are private, and a cloud store would need accounts and
/// break the free, offline promise of the app.
class ExperienceEntry {
  const ExperienceEntry({
    this.title = '',
    this.organisation = '',
    this.dates = '',
    this.bullets = '',
  });

  final String title;
  final String organisation;
  final String dates;

  /// One achievement per line.
  final String bullets;

  bool get isEmpty =>
      title.trim().isEmpty &&
      organisation.trim().isEmpty &&
      dates.trim().isEmpty &&
      bullets.trim().isEmpty;

  Map<String, dynamic> toJson() => {
    'title': title,
    'organisation': organisation,
    'dates': dates,
    'bullets': bullets,
  };

  factory ExperienceEntry.fromJson(Map<String, dynamic> json) =>
      ExperienceEntry(
        title: json['title'] as String? ?? '',
        organisation: json['organisation'] as String? ?? '',
        dates: json['dates'] as String? ?? '',
        bullets: json['bullets'] as String? ?? '',
      );
}

class ProjectEntry {
  const ProjectEntry({
    this.title = '',
    this.tech = '',
    this.dates = '',
    this.bullets = '',
  });

  final String title;

  /// Tools/technologies used, e.g. "Flutter, Firebase".
  final String tech;
  final String dates;

  /// One achievement per line.
  final String bullets;

  bool get isEmpty =>
      title.trim().isEmpty &&
      tech.trim().isEmpty &&
      dates.trim().isEmpty &&
      bullets.trim().isEmpty;

  Map<String, dynamic> toJson() => {
    'title': title,
    'tech': tech,
    'dates': dates,
    'bullets': bullets,
  };

  factory ProjectEntry.fromJson(Map<String, dynamic> json) => ProjectEntry(
    title: json['title'] as String? ?? '',
    tech: json['tech'] as String? ?? '',
    dates: json['dates'] as String? ?? '',
    bullets: json['bullets'] as String? ?? '',
  );
}

class EducationEntry {
  const EducationEntry({
    this.degree = '',
    this.institution = '',
    this.years = '',
    this.details = '',
  });

  final String degree;
  final String institution;
  final String years;

  /// CGPA, relevant coursework, honours — free text, one line.
  final String details;

  bool get isEmpty =>
      degree.trim().isEmpty &&
      institution.trim().isEmpty &&
      years.trim().isEmpty &&
      details.trim().isEmpty;

  Map<String, dynamic> toJson() => {
    'degree': degree,
    'institution': institution,
    'years': years,
    'details': details,
  };

  factory EducationEntry.fromJson(Map<String, dynamic> json) => EducationEntry(
    degree: json['degree'] as String? ?? '',
    institution: json['institution'] as String? ?? '',
    years: json['years'] as String? ?? '',
    details: json['details'] as String? ?? '',
  );
}

/// One CV draft: everything the builder form holds.
class CvDraft {
  CvDraft({
    required this.id,
    this.title = '',
    this.fullName = '',
    this.targetRole = '',
    this.email = '',
    this.phone = '',
    this.city = '',
    this.linkedin = '',
    this.github = '',
    this.summary = '',
    List<String>? skills,
    List<ExperienceEntry>? experiences,
    List<ProjectEntry>? projects,
    List<EducationEntry>? education,
    this.certifications = '',
    this.languages = '',
    this.templateId = 'classic',
    this.accentId = 'navy',
    DateTime? updatedAt,
  }) : skills = skills ?? const [],
       experiences = experiences ?? const [],
       projects = projects ?? const [],
       education = education ?? const [],
       updatedAt = updatedAt ?? DateTime.now();

  final String id;

  /// Name of the saved draft, e.g. "Flutter Intern CV".
  final String title;
  final String fullName;
  final String targetRole;
  final String email;
  final String phone;
  final String city;
  final String linkedin;
  final String github;
  final String summary;
  final List<String> skills;
  final List<ExperienceEntry> experiences;
  final List<ProjectEntry> projects;
  final List<EducationEntry> education;

  /// One certification per line.
  final String certifications;

  /// One language per line, or comma-separated.
  final String languages;
  final String templateId;
  final String accentId;
  final DateTime updatedAt;

  bool get isBlank =>
      fullName.trim().isEmpty &&
      targetRole.trim().isEmpty &&
      email.trim().isEmpty &&
      summary.trim().isEmpty &&
      skills.isEmpty &&
      experiences.every((e) => e.isEmpty) &&
      projects.every((e) => e.isEmpty) &&
      education.every((e) => e.isEmpty);

  CvDraft copyWith({
    String? id,
    String? title,
    String? fullName,
    String? targetRole,
    String? email,
    String? phone,
    String? city,
    String? linkedin,
    String? github,
    String? summary,
    List<String>? skills,
    List<ExperienceEntry>? experiences,
    List<ProjectEntry>? projects,
    List<EducationEntry>? education,
    String? certifications,
    String? languages,
    String? templateId,
    String? accentId,
    DateTime? updatedAt,
  }) {
    return CvDraft(
      id: id ?? this.id,
      title: title ?? this.title,
      fullName: fullName ?? this.fullName,
      targetRole: targetRole ?? this.targetRole,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      city: city ?? this.city,
      linkedin: linkedin ?? this.linkedin,
      github: github ?? this.github,
      summary: summary ?? this.summary,
      skills: skills ?? this.skills,
      experiences: experiences ?? this.experiences,
      projects: projects ?? this.projects,
      education: education ?? this.education,
      certifications: certifications ?? this.certifications,
      languages: languages ?? this.languages,
      templateId: templateId ?? this.templateId,
      accentId: accentId ?? this.accentId,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'fullName': fullName,
    'targetRole': targetRole,
    'email': email,
    'phone': phone,
    'city': city,
    'linkedin': linkedin,
    'github': github,
    'summary': summary,
    'skills': skills,
    'experiences': experiences.map((e) => e.toJson()).toList(),
    'projects': projects.map((e) => e.toJson()).toList(),
    'education': education.map((e) => e.toJson()).toList(),
    'certifications': certifications,
    'languages': languages,
    'templateId': templateId,
    'accentId': accentId,
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory CvDraft.fromJson(Map<String, dynamic> json) {
    List<T> entries<T>(String key, T Function(Map<String, dynamic>) parse) {
      final raw = json[key] as List<dynamic>? ?? const [];
      return raw.map((e) => parse(e as Map<String, dynamic>)).toList();
    }

    return CvDraft(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      targetRole: json['targetRole'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      city: json['city'] as String? ?? '',
      linkedin: json['linkedin'] as String? ?? '',
      github: json['github'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      skills: (json['skills'] as List<dynamic>? ?? const [])
          .map((e) => e as String)
          .toList(),
      experiences: entries('experiences', ExperienceEntry.fromJson),
      projects: entries('projects', ProjectEntry.fromJson),
      education: entries('education', EducationEntry.fromJson),
      certifications: json['certifications'] as String? ?? '',
      languages: json['languages'] as String? ?? '',
      templateId: json['templateId'] as String? ?? 'classic',
      accentId: json['accentId'] as String? ?? 'navy',
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  static String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  factory CvDraft.blank() => CvDraft(id: newId());

  /// Clearly-editable example data so a first-time user sees a complete,
  /// strong CV and can replace every line with their own facts.
  factory CvDraft.example() => CvDraft(
    id: newId(),
    title: 'Example CV (edit me)',
    fullName: 'Ayesha Khan',
    targetRole: 'Flutter Developer Intern',
    email: 'ayesha.khan@example.com',
    phone: '+92 300 1234567',
    city: 'Lahore, Pakistan',
    linkedin: 'linkedin.com/in/ayeshakhan',
    github: 'github.com/ayeshakhan',
    summary:
        'Software Engineering undergraduate building Flutter apps with '
        'Firebase and REST APIs. Looking for a Flutter internship where I '
        'can ship real features and learn from a product team.',
    skills: const [
      'Flutter',
      'Dart',
      'Firebase',
      'REST APIs',
      'Git',
      'GitHub',
      'SQL',
      'Figma',
      'UI/UX Design',
      'Problem Solving',
    ],
    experiences: const [
      ExperienceEntry(
        title: 'Mobile App Development Intern',
        organisation: 'Campus Tech Society',
        dates: 'Jun 2026 - Aug 2026',
        bullets:
            'Built an event check-in feature in Flutter used by 120 students '
            'at society events\n'
            'Improved app start-up time by 35% by lazy-loading images\n'
            'Tested releases with 15 students and fixed reported issues '
            'before each event',
      ),
    ],
    projects: const [
      ProjectEntry(
        title: 'Study Planner',
        tech: 'Flutter, Dart, Firebase',
        dates: '2026',
        bullets:
            'Developed a study planner with reminders and offline storage, '
            'used by 40 classmates\n'
            'Designed the interface in Figma and implemented it with '
            'reusable widgets',
      ),
      ProjectEntry(
        title: 'Expense Tracker',
        tech: 'Flutter, SQL',
        dates: '2025',
        bullets:
            'Created an expense tracker with 12 categories and monthly '
            'charts\n'
            'Launched it to 25 students and improved the reports from '
            'their feedback',
      ),
    ],
    education: const [
      EducationEntry(
        degree: 'BS Software Engineering',
        institution: 'Riphah International University, Sahiwal',
        years: '2024 - 2028',
        details:
            'CGPA 3.40. Relevant coursework: Data Structures, OOP, '
            'Database Systems',
      ),
    ],
    certifications: 'Google UX Design Certificate (2026)',
    languages: 'Urdu (native), English (professional)',
    templateId: 'classic',
    accentId: 'navy',
  );
}
