import 'active_event_effect.dart';

enum ActiveEventTrigger { always, recentClicks, projectInProgress }

final class ActiveEventDefinition {
  const ActiveEventDefinition({
    required this.id,
    required this.name,
    required this.description,
    required this.trigger,
    required this.acceptLimit,
    required this.duration,
    required this.weight,
    required this.effects,
  });

  final String id;
  final String name;
  final String description;
  final ActiveEventTrigger trigger;
  final Duration acceptLimit;
  final Duration duration;
  final int weight;
  final List<ActiveEventEffect> effects;
}
