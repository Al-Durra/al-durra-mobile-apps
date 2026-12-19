import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';

import '../../../core/network/api_constants.dart';

class Faq extends Equatable {
  const Faq({required this.id, required this.question, required this.answer});

  factory Faq.fromJson(Map<String, dynamic> json) => Faq(
    id: Json.integer(json, ['id']) ?? 0,
    question: Json.text(json, ['question']) ?? '',
    answer: Json.text(json, ['answer']) ?? '',
  );

  final int id;
  final String question;
  final String answer;

  @override
  List<Object?> get props => [id, question, answer];
}

class PolicySection extends Equatable {
  const PolicySection({required this.heading, required this.body});

  factory PolicySection.fromJson(Map<String, dynamic> json) =>
      PolicySection(heading: Json.text(json, ['heading']) ?? '', body: Json.text(json, ['body']) ?? '');

  final String heading;
  final String body;

  @override
  List<Object?> get props => [heading, body];
}

class Policy extends Equatable {
  const Policy({required this.slug, required this.title, this.intro = '', this.updatedAt, this.sections = const []});

  factory Policy.fromJson(Map<String, dynamic> json) => Policy(
    slug: Json.text(json, ['slug']) ?? '',
    title: Json.text(json, ['title']) ?? '',
    intro: Json.text(json, ['intro']) ?? '',
    updatedAt: StoreDate.parse(Json.text(json, ['updatedAt'])),
    sections: Json.list(json['sections'], PolicySection.fromJson),
  );

  final String slug;
  final String title;
  final String intro;
  final DateTime? updatedAt;
  final List<PolicySection> sections;

  @override
  List<Object?> get props => [slug, title, intro, updatedAt, sections];
}

class Branch extends Equatable {
  const Branch({
    required this.id,
    required this.name,
    this.city = '',
    this.address = '',
    this.hours = '',
    this.phone,
    this.phoneDisplay,
    this.mapUrl,
  });

  factory Branch.fromJson(Map<String, dynamic> json) => Branch(
    id: Json.integer(json, ['id']) ?? 0,
    name: Json.text(json, ['name']) ?? '',
    city: Json.text(json, ['city']) ?? '',
    address: Json.text(json, ['address']) ?? '',
    hours: Json.text(json, ['hours']) ?? '',
    phone: Json.text(json, ['phone']),
    phoneDisplay: Json.text(json, ['phoneDisplay']),
    mapUrl: Json.text(json, ['mapUrl', 'directionsUrl']),
  );

  final int id;
  final String name;
  final String city;
  final String address;
  final String hours;
  final String? phone;
  final String? phoneDisplay;
  final String? mapUrl;

  /// The branch's map link, or a search for its address.
  String get directions =>
      mapUrl ??
      Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': '$name, $address, $city'}).toString();

  @override
  List<Object?> get props => [id, name, city, address, hours, phone, phoneDisplay, mapUrl];
}

class AboutStats extends Equatable {
  const AboutStats({this.branches = 0, this.brands = 0, this.products = 0});

  factory AboutStats.fromJson(Map<String, dynamic> json) => AboutStats(
    branches: Json.integer(json, ['branches']) ?? 0,
    brands: Json.integer(json, ['brands']) ?? 0,
    products: Json.integer(json, ['products']) ?? 0,
  );

  final int branches;
  final int brands;
  final int products;

  @override
  List<Object?> get props => [branches, brands, products];
}

/// The website's `ContactSubject`.
enum ContactSubject { product, order, warranty, complaint, other }

class ContentRepository extends BaseRepository {
  List<T> _list<T>(dynamic json, T Function(Map<String, dynamic>) item) => Json.list(Json.map(json)['data'], item);

  Future<Result<List<Faq>, Failure>> faqs() => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.faqs),
    mapper: (j) => _list(j, Faq.fromJson),
  );

  Future<Result<List<Policy>, Failure>> policies() => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.policies),
    mapper: (j) => _list(j, Policy.fromJson),
  );

  Future<Result<Policy, Failure>> policy(String slug) => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.policy(slug)),
    mapper: (j) => Policy.fromJson(Json.data(j)),
  );

  Future<Result<List<Branch>, Failure>> branches() => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.branches),
    mapper: (j) => _list(j, Branch.fromJson),
  );

  Future<Result<AboutStats, Failure>> about() => guard(
    NetworkRequest(method: RequestMethod.get, path: ApiConstants.about),
    mapper: (j) => AboutStats.fromJson(Json.data(j)),
  );

  Future<Result<void, Failure>> contact({
    required String name,
    required String email,
    String? phone,
    required ContactSubject subject,
    required String message,
  }) => guard(
    NetworkRequest(
      method: RequestMethod.post,
      path: ApiConstants.contact,
      body: {'name': name, 'email': email, 'phone': ?phone, 'subject': subject.name, 'message': message},
    ),
    mapper: (_) {},
  );
}
