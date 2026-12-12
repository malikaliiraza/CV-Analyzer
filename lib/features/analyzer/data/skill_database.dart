/// Curated skill dictionary for CV analysis.
///
/// Each canonical skill maps to the spellings a CV might use for it, so
/// "React.js" counts as React and "MS Excel" counts as Excel. Detection is
/// case-insensitive and word-boundary aware, so "Java" never matches
/// "JavaScript" and "C" never matches "CSS".
class SkillDatabase {
  /// Canonical skill name -> spellings that count as that skill.
  static const Map<String, List<String>> skills = {
    'Flutter': ['flutter'],
    'Dart': ['dart'],
    'Python': ['python'],
    'Java': ['java'],
    'C++': ['c++'],
    'C': ['c language'],
    'JavaScript': ['javascript', 'js'],
    'TypeScript': ['typescript', 'ts'],
    'React': ['react', 'react.js', 'reactjs'],
    'HTML': ['html', 'html5'],
    'CSS': ['css', 'css3'],
    'SQL': ['sql'],
    'MySQL': ['mysql'],
    'PostgreSQL': ['postgresql', 'postgres'],
    'MongoDB': ['mongodb', 'mongo'],
    'Firebase': ['firebase', 'firestore'],
    'Git': ['git'],
    'GitHub': ['github'],
    'REST APIs': ['rest api', 'rest apis', 'restful', 'rest'],
    'Django': ['django'],
    'Flask': ['flask'],
    'Node.js': ['node.js', 'nodejs', 'node js'],
    'PHP': ['php'],
    'Laravel': ['laravel'],
    'WordPress': ['wordpress', 'wp'],
    'Figma': ['figma'],
    'UI/UX Design': ['ui/ux', 'ui ux', 'ux design', 'ui design'],
    'Android': ['android'],
    'iOS': ['ios'],
    'Kotlin': ['kotlin'],
    'Swift': ['swift'],
    'Docker': ['docker'],
    'AWS': ['aws', 'amazon web services'],
    'Linux': ['linux', 'ubuntu'],
    'Excel': ['excel', 'ms excel', 'microsoft excel'],
    'Machine Learning': ['machine learning', 'ml'],
    'Data Analysis': ['data analysis', 'data analytics'],
    'TensorFlow': ['tensorflow'],
    'OOP': ['oop', 'object-oriented', 'object oriented'],
    'Data Structures': ['data structures'],
    'Problem Solving': ['problem solving', 'problem-solving'],
    'Communication': ['communication'],
    'Agile': ['agile', 'scrum'],
    'Next.js': ['next.js', 'nextjs'],
    'Tailwind CSS': ['tailwind css', 'tailwindcss', 'tailwind'],
    'Vue.js': ['vue.js', 'vuejs'],
    'Express': ['express.js', 'expressjs'],
    'Spring Boot': ['spring boot', 'springboot'],
    'Supabase': ['supabase'],
    'SQLite': ['sqlite'],
    'React Native': ['react native'],
    'Postman': ['postman'],
    'Software Testing': [
      'software testing',
      'manual testing',
      'qa testing',
      'test cases',
      'test case',
    ],
    'Selenium': ['selenium'],
    'Jira': ['jira'],
    'Power BI': ['power bi', 'powerbi'],
    'Tableau': ['tableau'],
    'Statistics': ['statistics', 'statistical analysis'],
    'NumPy': ['numpy'],
    'Pandas': ['pandas'],
    'C#': ['c#'],
    'State Management': [
      'state management',
      'provider',
      'bloc',
      'riverpod',
      'getx',
    ],
  };

  /// Skill -> the category it belongs to, for the breakdown on the result page.
  static const Map<String, String> categories = {
    'Flutter': 'Mobile',
    'Dart': 'Mobile',
    'Android': 'Mobile',
    'iOS': 'Mobile',
    'Kotlin': 'Mobile',
    'Swift': 'Mobile',
    'Python': 'Languages',
    'Java': 'Languages',
    'C++': 'Languages',
    'C': 'Languages',
    'JavaScript': 'Web',
    'TypeScript': 'Web',
    'React': 'Web',
    'HTML': 'Web',
    'CSS': 'Web',
    'PHP': 'Web',
    'Laravel': 'Web',
    'WordPress': 'Web',
    'Node.js': 'Web',
    'SQL': 'Data',
    'MySQL': 'Data',
    'PostgreSQL': 'Data',
    'MongoDB': 'Data',
    'Excel': 'Data',
    'Data Analysis': 'Data',
    'Machine Learning': 'Data',
    'TensorFlow': 'Data',
    'Firebase': 'Tools',
    'Git': 'Tools',
    'GitHub': 'Tools',
    'REST APIs': 'Tools',
    'Django': 'Tools',
    'Flask': 'Tools',
    'Figma': 'Tools',
    'UI/UX Design': 'Tools',
    'Docker': 'Tools',
    'AWS': 'Tools',
    'Linux': 'Tools',
    'OOP': 'Core CS',
    'Data Structures': 'Core CS',
    'Problem Solving': 'Core CS',
    'Communication': 'Core CS',
    'Agile': 'Core CS',
    'Next.js': 'Web',
    'Tailwind CSS': 'Web',
    'Vue.js': 'Web',
    'Express': 'Web',
    'Spring Boot': 'Tools',
    'Supabase': 'Tools',
    'SQLite': 'Data',
    'React Native': 'Mobile',
    'Postman': 'Tools',
    'Software Testing': 'Tools',
    'Selenium': 'Tools',
    'Jira': 'Tools',
    'Power BI': 'Data',
    'Tableau': 'Data',
    'Statistics': 'Data',
    'NumPy': 'Data',
    'Pandas': 'Data',
    'C#': 'Languages',
    'State Management': 'Mobile',
  };

  /// All canonical skills grouped by category, for the builder's picker.
  static Map<String, List<String>> get byCategory {
    final out = <String, List<String>>{};
    for (final skill in skills.keys) {
      final category = categories[skill] ?? 'Other';
      out.putIfAbsent(category, () => []).add(skill);
    }
    return out;
  }

  /// Finds every canonical skill mentioned in [text], in dictionary order.
  static List<String> detectSkills(String text) {
    final normalized = ' ${text.toLowerCase()} ';
    final found = <String>[];
    for (final entry in skills.entries) {
      for (final alias in entry.value) {
        // Word-boundary match, with '+' and '.' escaped by RegExp.escape.
        // "js" must not match inside "node.js", so aliases with dots are
        // matched literally and plain-word aliases need boundaries.
        final pattern = RegExp(
          '(?<![a-z0-9+._])${RegExp.escape(alias)}(?![a-z0-9+._])',
        );
        if (pattern.hasMatch(normalized)) {
          found.add(entry.key);
          break;
        }
      }
    }
    return found;
  }
}
