/// Target roles for the role-fit match.
///
/// These are the student-friendly roles a Pakistani software-engineering
/// undergraduate realistically applies for — internships and junior posts at
/// software houses, not senior or US-only roles. Each role lists the skills
/// recruiters actually screen for, so the match is honest about what is
/// missing instead of flattering the CV.
class RoleDefinition {
  const RoleDefinition({
    required this.title,
    required this.tagline,
    required this.requiredSkills,
    required this.niceToHave,
  });

  final String title;
  final String tagline;
  final List<String> requiredSkills;
  final List<String> niceToHave;
}

class RoleDefinitions {
  static const List<RoleDefinition> all = [
    RoleDefinition(
      title: 'Flutter Intern',
      tagline:
          'Mobile apps with Flutter — the most hired intern stack in Pakistan',
      requiredSkills: [
        'Flutter',
        'Dart',
        'Git',
        'GitHub',
        'REST APIs',
        'Firebase',
      ],
      niceToHave: ['State Management', 'Android', 'UI/UX Design', 'Figma'],
    ),
    RoleDefinition(
      title: 'Junior Web Developer',
      tagline: 'Websites and web apps — HTML/CSS/JS plus a backend basics',
      requiredSkills: ['HTML', 'CSS', 'JavaScript', 'Git', 'REST APIs', 'SQL'],
      niceToHave: ['React', 'Next.js', 'Tailwind CSS', 'Node.js', 'MySQL'],
    ),
    RoleDefinition(
      title: 'Python Developer Intern',
      tagline: 'Backend and automation with Python and Django/Flask',
      requiredSkills: ['Python', 'SQL', 'Git', 'Django', 'REST APIs'],
      niceToHave: ['Flask', 'PostgreSQL', 'Docker', 'Linux', 'Data Analysis'],
    ),
    RoleDefinition(
      title: 'Junior C++ Developer',
      tagline: 'Systems and desktop work — strong OOP and data structures',
      requiredSkills: [
        'C++',
        'OOP',
        'Data Structures',
        'Problem Solving',
        'Git',
      ],
      niceToHave: ['C', 'SQL', 'Linux', 'Communication'],
    ),
    RoleDefinition(
      title: 'Data Analyst Intern',
      tagline: 'Turn data into reports — SQL, Excel and Python basics',
      requiredSkills: [
        'SQL',
        'Excel',
        'Python',
        'Data Analysis',
        'Communication',
      ],
      niceToHave: ['Power BI', 'Tableau', 'Pandas', 'PostgreSQL'],
    ),
    RoleDefinition(
      title: 'UI/UX Design Intern',
      tagline: 'Interfaces in Figma, handed off cleanly to developers',
      requiredSkills: ['Figma', 'UI/UX Design', 'HTML', 'CSS', 'Communication'],
      niceToHave: ['Flutter', 'JavaScript', 'Agile', 'Problem Solving'],
    ),
    RoleDefinition(
      title: 'Backend Developer Intern',
      tagline: 'APIs and databases behind the app — Node, SQL and REST',
      requiredSkills: [
        'Node.js',
        'Express',
        'SQL',
        'REST APIs',
        'Git',
        'PostgreSQL',
      ],
      niceToHave: ['Supabase', 'MongoDB', 'Docker', 'TypeScript', 'MySQL'],
    ),
    RoleDefinition(
      title: 'QA / Software Testing Intern',
      tagline: 'Find bugs before users do — test cases, Postman and Jira',
      requiredSkills: [
        'Software Testing',
        'Postman',
        'Jira',
        'SQL',
        'Communication',
      ],
      niceToHave: ['Selenium', 'Agile', 'Git', 'Python', 'Problem Solving'],
    ),
    RoleDefinition(
      title: 'Data Science Intern',
      tagline: 'Python, statistics and machine learning on real datasets',
      requiredSkills: [
        'Python',
        'Statistics',
        'NumPy',
        'Pandas',
        'Machine Learning',
        'SQL',
      ],
      niceToHave: ['Power BI', 'Tableau', 'TensorFlow', 'Data Analysis'],
    ),
  ];
}
