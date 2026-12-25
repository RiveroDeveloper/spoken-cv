/// What a CV holds, which part of it each spoken section fills, and how the
/// written result is laid out. The page on screen and the PDF both read from here.
class CvField {
  const CvField(this.key, this.label, {this.hint = '', this.long = false});
  final String key;
  final String label;
  final String hint;
  final bool long;
}

class CvSection {
  const CvSection({
    required this.id,
    required this.title,
    required this.ask,
    required this.fields,
    this.more = const [],
    this.fallback,
  });
  final String id;
  final String title;

  /// What to say out loud.
  final String ask;
  final List<CvField> fields;

  /// Optional fields, folded away until asked for.
  final List<CvField> more;

  /// Where the raw words go when they could not be sorted into fields.
  final String? fallback;

  Iterable<CvField> get all => fields.followedBy(more);
}

const _entryHint = 'Role, Company (2021 to 2024)\n- What you did\n\nLeave an empty line between jobs';

const cvSections = <CvSection>[
  CvSection(
    id: 'personal_info',
    title: 'About you',
    ask: 'Say your full name, your job title, where you live, your phone and your email.',
    fields: [
      CvField('nombres', 'First names'),
      CvField('apellidos', 'Last names'),
      CvField('profesion', 'Job title'),
      CvField('correo', 'Email'),
      CvField('telefono', 'Phone'),
      CvField('direccion', 'City or address'),
    ],
    more: [
      CvField('linkedin', 'LinkedIn'),
      CvField('github', 'GitHub'),
      CvField('portafolio', 'Portfolio'),
      CvField('nacionalidad', 'Nationality'),
      CvField('fecha_nacimiento', 'Date of birth'),
      CvField('estado_civil', 'Marital status'),
    ],
  ),
  CvSection(
    id: 'professional_profile',
    title: 'Profile',
    ask: 'In a few sentences, say what you do, what you are good at and what you want next.',
    fallback: 'perfil_profesional',
    fields: [
      CvField('perfil_profesional', 'Summary', long: true),
      CvField('objetivos_profesionales', 'What you want next', long: true),
    ],
  ),
  CvSection(
    id: 'work_experience',
    title: 'Experience',
    ask: 'Start with your latest job: the company, your role, the dates and what you achieved.',
    fallback: 'experiencia_laboral',
    fields: [CvField('experiencia_laboral', 'Jobs', long: true, hint: _entryHint)],
    more: [
      CvField('proyectos', 'Projects', long: true),
      CvField('experiencia_internacional', 'International experience', long: true),
    ],
  ),
  CvSection(
    id: 'education',
    title: 'Education',
    ask: 'Name what you studied, where, and the year you finished.',
    fallback: 'educacion',
    fields: [
      CvField(
        'educacion',
        'Studies',
        long: true,
        hint: 'Degree, School (2016 to 2020)\n\nLeave an empty line between studies',
      ),
    ],
  ),
  CvSection(
    id: 'skills',
    title: 'Skills',
    ask: 'List your skills, the tools you use and any certificates you hold.',
    fallback: 'habilidades',
    fields: [
      CvField('habilidades', 'Skills', long: true, hint: 'Separated by commas'),
      CvField('certificaciones', 'Certificates', long: true),
    ],
  ),
  CvSection(
    id: 'languages',
    title: 'Languages',
    ask: 'Say which languages you speak and how well. Add awards or volunteering if you have any.',
    fallback: 'idiomas',
    fields: [CvField('idiomas', 'Languages', hint: 'English, native. Spanish, fluent')],
    more: [
      CvField('premios', 'Awards', long: true),
      CvField('voluntariados', 'Volunteering', long: true),
      CvField('publicaciones', 'Publications', long: true),
    ],
  ),
  CvSection(
    id: 'references',
    title: 'References',
    ask: 'Name people who can recommend you and how to reach them. Skip this if you prefer.',
    fallback: 'referencias',
    fields: [CvField('referencias', 'References', long: true)],
    more: [
      CvField('disponibilidad_entrevistas', 'Interview availability'),
      CvField('expectativas_laborales', 'Job expectations'),
      CvField('permisos_documentacion', 'Work permits'),
      CvField('vehiculo_licencias', 'Driving licence'),
      CvField('contacto_emergencia', 'Emergency contact'),
    ],
  ),
];

final cvKeys = [for (final s in cvSections) ...s.all.map((f) => f.key)];

typedef CvValues = Map<String, String>;

bool sectionStarted(CvSection s, CvValues v) => s.all.any((f) => (v[f.key] ?? '').trim().isNotEmpty);

/// One entry inside a part: a job, a degree, a paragraph.
class CvEntry {
  const CvEntry({this.title, this.lines = const [], this.bullets = const []});
  final String? title;
  final List<String> lines;
  final List<String> bullets;
}

/// A labelled block of the page.
class CvPart {
  const CvPart(this.section, this.label, this.entries);
  final String section;
  final String label;
  final List<CvEntry> entries;
}

/// Headings follow the language of the CV, which is the language spoken.
const _es = {
  'Profile': 'Perfil',
  'Experience': 'Experiencia',
  'Projects': 'Proyectos',
  'International': 'Internacional',
  'Education': 'Formación',
  'Skills': 'Habilidades',
  'Certificates': 'Certificados',
  'Languages': 'Idiomas',
  'Awards': 'Premios',
  'Volunteering': 'Voluntariado',
  'Publications': 'Publicaciones',
  'Details': 'Datos',
  'References': 'Referencias',
  'Nationality': 'Nacionalidad',
  'Born': 'Nacimiento',
  'Marital status': 'Estado civil',
  'Work permits': 'Permisos',
  'Driving licence': 'Licencia de conducir',
  'Availability': 'Disponibilidad',
  'Expectations': 'Expectativas',
  'Emergency contact': 'Contacto de emergencia',
};

String heading(String en, String lang) => lang == 'es' ? _es[en] ?? en : en;

final _bullet = RegExp(r'^\s*[-*•–]\s+');

List<CvEntry> _entries(String text) {
  final out = <CvEntry>[];
  for (final block in text.trim().split(RegExp(r'\n\s*\n'))) {
    final lines = [for (final l in block.split('\n')) if (l.trim().isNotEmpty) l.trim()];
    if (lines.isEmpty) continue;
    final titled = !_bullet.hasMatch(lines.first) && lines.first.length <= 110;
    final rest = titled ? lines.skip(1) : lines;
    out.add(CvEntry(
      title: titled ? lines.first : null,
      lines: [for (final l in rest) if (!_bullet.hasMatch(l)) l],
      bullets: [for (final l in rest) if (_bullet.hasMatch(l)) l.replaceFirst(_bullet, '')],
    ));
  }
  return out;
}

List<CvEntry> _prose(String text) {
  final lines = [for (final l in text.split('\n')) if (l.trim().isNotEmpty) l.trim()];
  if (lines.isEmpty) return const [];
  return [
    CvEntry(
      lines: [for (final l in lines) if (!_bullet.hasMatch(l)) l],
      bullets: [for (final l in lines) if (_bullet.hasMatch(l)) l.replaceFirst(_bullet, '')],
    ),
  ];
}

String cvName(CvValues v) => '${v['nombres'] ?? ''} ${v['apellidos'] ?? ''}'.trim();

List<String> cvContact(CvValues v) => [
      for (final k in const ['correo', 'telefono', 'direccion', 'linkedin', 'github', 'portafolio'])
        if ((v[k] ?? '').trim().isNotEmpty) v[k]!.trim(),
    ];

/// Every filled field, in reading order. Nothing that was typed is left out.
List<CvPart> cvParts(CvValues v, String lang) {
  String get(String k) => (v[k] ?? '').trim();
  final parts = <CvPart>[];
  void add(String section, String label, List<CvEntry> entries) {
    if (entries.isNotEmpty) parts.add(CvPart(section, heading(label, lang), entries));
  }

  add('professional_profile', 'Profile', [
    ..._prose(get('perfil_profesional')),
    ..._prose(get('objetivos_profesionales')),
  ]);
  add('work_experience', 'Experience', _entries(get('experiencia_laboral')));
  add('work_experience', 'Projects', _entries(get('proyectos')));
  add('work_experience', 'International', _prose(get('experiencia_internacional')));
  add('education', 'Education', _entries(get('educacion')));
  add('skills', 'Skills', _prose(get('habilidades')));
  add('skills', 'Certificates', _prose(get('certificaciones')));
  add('languages', 'Languages', _prose(get('idiomas')));
  add('languages', 'Awards', _prose(get('premios')));
  add('languages', 'Volunteering', _entries(get('voluntariados')));
  add('languages', 'Publications', _prose(get('publicaciones')));
  add('references', 'Details', [
    for (final (k, label) in const [
      ('nacionalidad', 'Nationality'),
      ('fecha_nacimiento', 'Born'),
      ('estado_civil', 'Marital status'),
      ('permisos_documentacion', 'Work permits'),
      ('vehiculo_licencias', 'Driving licence'),
      ('disponibilidad_entrevistas', 'Availability'),
      ('expectativas_laborales', 'Expectations'),
      ('contacto_emergencia', 'Emergency contact'),
    ])
      if (get(k).isNotEmpty) CvEntry(lines: ['${heading(label, lang)}: ${get(k)}']),
  ]);
  add('references', 'References', _entries(get('referencias')));
  return parts;
}

/// A made-up person, always shown with the word "Example" next to it.
const cvExample = <String, String>{
  'nombres': 'Elena',
  'apellidos': 'Marín Soto',
  'profesion': 'Product designer',
  'correo': 'elena@example.com',
  'telefono': '+57 300 000 0000',
  'direccion': 'Medellín, Colombia',
  'perfil_profesional':
      'Product designer with six years of experience turning busy tools into calm ones. '
      'I work closely with engineers and test early with the people who will use the result.',
  'experiencia_laboral':
      'Senior product designer, Lumbre Studio (2022 to today)\n'
      '- Redesigned the booking flow and cut the steps from nine to four\n'
      '- Lead a team of three designers\n\n'
      'Interface designer, Casa Norte (2019 to 2022)\n'
      '- Built the first shared component library',
  'educacion': 'Industrial design, Universidad del Valle (2014 to 2019)',
  'habilidades': 'Interface design, user research, prototyping, design systems, Figma, HTML and CSS',
  'idiomas': 'Spanish, native. English, fluent. Portuguese, basic',
};
