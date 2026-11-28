class CampingDestination {
  final String id;
  final String name;
  final String location;
  final String image;
  final int ticketPrice;
  final String priceLabel;
  final String priceUnit;
  final String? additionalCost;
  final double? rating;
  final String? ratingSource;
  final String difficulty;
  final String description;
  final List<String> facilities;
  final String? informationSource;

  const CampingDestination({
    required this.id,
    required this.name,
    required this.location,
    required this.image,
    required this.ticketPrice,
    this.priceLabel = 'Estimasi biaya',
    this.priceUnit = '/orang',
    this.additionalCost,
    this.rating,
    this.ratingSource,
    required this.difficulty,
    required this.description,
    required this.facilities,
    this.informationSource,
  });
}
