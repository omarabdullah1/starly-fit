/// All account roles. Crew roles are ordered by hierarchy rank.
enum UserRole {
  client('client', 'Member', 0),
  trainer('trainer', 'Trainer', 1),
  assistant('assistant', 'Assistant', 2),
  fitnessManager('fitness_manager', 'Fitness Manager', 3),
  fitnessDirector('fitness_director', 'Fitness Director', 4);

  const UserRole(this.key, this.label, this.rank);

  final String key;
  final String label;
  final int rank;

  bool get isCrew => this != UserRole.client;
  bool get isTrainer => this == UserRole.trainer;
  bool get isAssistant => this == UserRole.assistant;
  bool get isManager => this == UserRole.fitnessManager;
  bool get isDirector => this == UserRole.fitnessDirector;

  /// Assistant and above can see branch-wide insights.
  bool get canSeeInsights => rank >= UserRole.assistant.rank;

  static UserRole fromKey(String? key) =>
      UserRole.values.firstWhere((r) => r.key == key, orElse: () => UserRole.client);
}

enum Gender {
  male('male', 'Male'),
  female('female', 'Female');

  const Gender(this.key, this.label);

  final String key;
  final String label;

  static Gender fromKey(String? key) => key == Gender.female.key ? Gender.female : Gender.male;
}
