import 'package:equatable/equatable.dart';
export 'package:onepanel_client/data/models/ssl_detail_models.dart';
export 'package:onepanel_client/data/models/website_ssl_crud_models.dart';

/// SSL certificate type enumeration
enum SSLCertificateType {
  selfSigned('self-signed'),
  letsEncrypt('lets-encrypt'),
  custom('custom');

  const SSLCertificateType(this.value);
  final String value;

  static SSLCertificateType fromString(String value) {
    return SSLCertificateType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => SSLCertificateType.custom,
    );
  }
}

/// SSL certificate status enumeration
enum SSLCertificateStatus {
  valid('valid'),
  expired('expired'),
  expiring('expiring'),
  invalid('invalid'),
  pending('pending');

  const SSLCertificateStatus(this.value);
  final String value;

  static SSLCertificateStatus fromString(String value) {
    return SSLCertificateStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => SSLCertificateStatus.invalid,
    );
  }
}

/// SSL certificate creation request model
class SSLCertificateCreate extends Equatable {
  final List<String> domains;
  final String certificateType;
  final String? email;
  final String? privateKey;
  final String? certificate;
  final String? chain;
  final String? keyType;
  final bool? autoRenew;
  final int? websiteId;

  const SSLCertificateCreate({
    required this.domains,
    required this.certificateType,
    this.email,
    this.privateKey,
    this.certificate,
    this.chain,
    this.keyType,
    this.autoRenew,
    this.websiteId,
  });

  factory SSLCertificateCreate.fromJson(Map<String, dynamic> json) {
    return SSLCertificateCreate(
      domains:
          (json['domains'] as List?)?.map((e) => e as String).toList() ?? [],
      certificateType: json['certificateType'] as String,
      email: json['email'] as String?,
      privateKey: json['privateKey'] as String?,
      certificate: json['certificate'] as String?,
      chain: json['chain'] as String?,
      keyType: json['keyType'] as String?,
      autoRenew: json['autoRenew'] as bool?,
      websiteId: json['websiteId'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'domains': domains,
      'certificateType': certificateType,
      'email': email,
      'privateKey': privateKey,
      'certificate': certificate,
      'chain': chain,
      'keyType': keyType,
      'autoRenew': autoRenew,
      'websiteId': websiteId,
    };
  }

  @override
  List<Object?> get props => [
        domains,
        certificateType,
        email,
        privateKey,
        certificate,
        chain,
        keyType,
        autoRenew,
        websiteId
      ];
}

/// SSL certificate search request model
class SSLCertificateSearch extends Equatable {
  final int? page;
  final int? pageSize;
  final String? search;
  final String? certificateType;
  final SSLCertificateStatus? status;
  final String? domain;

  const SSLCertificateSearch({
    this.page,
    this.pageSize,
    this.search,
    this.certificateType,
    this.status,
    this.domain,
  });

  factory SSLCertificateSearch.fromJson(Map<String, dynamic> json) {
    return SSLCertificateSearch(
      page: json['page'] as int?,
      pageSize: json['pageSize'] as int?,
      search: json['search'] as String?,
      certificateType: json['certificateType'] as String?,
      status: json['status'] != null
          ? SSLCertificateStatus.fromString(json['status'] as String)
          : null,
      domain: json['domain'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'page': page,
      'pageSize': pageSize,
      'search': search,
      'certificateType': certificateType,
      'status': status?.value,
      'domain': domain,
    };
  }

  @override
  List<Object?> get props =>
      [page, pageSize, search, certificateType, status, domain];
}

/// SSL certificate update request model
class SSLCertificateUpdate extends Equatable {
  final int id;
  final List<String>? domains;
  final bool? autoRenew;
  final String? email;
  final String? privateKey;
  final String? certificate;
  final String? chain;

  const SSLCertificateUpdate({
    required this.id,
    this.domains,
    this.autoRenew,
    this.email,
    this.privateKey,
    this.certificate,
    this.chain,
  });

  factory SSLCertificateUpdate.fromJson(Map<String, dynamic> json) {
    return SSLCertificateUpdate(
      id: json['id'] as int,
      domains: (json['domains'] as List?)?.map((e) => e as String).toList(),
      autoRenew: json['autoRenew'] as bool?,
      email: json['email'] as String?,
      privateKey: json['privateKey'] as String?,
      certificate: json['certificate'] as String?,
      chain: json['chain'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'domains': domains,
      'autoRenew': autoRenew,
      'email': email,
      'privateKey': privateKey,
      'certificate': certificate,
      'chain': chain,
    };
  }

  @override
  List<Object?> get props =>
      [id, domains, autoRenew, email, privateKey, certificate, chain];
}

/// SSL certificate operation model
class SSLCertificateOperate extends Equatable {
  final List<int> ids;
  final String operation;

  const SSLCertificateOperate({
    required this.ids,
    required this.operation,
  });

  factory SSLCertificateOperate.fromJson(Map<String, dynamic> json) {
    return SSLCertificateOperate(
      ids: (json['ids'] as List?)?.map((e) => e as int).toList() ?? [],
      operation: json['operation'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ids': ids,
      'operation': operation,
    };
  }

  @override
  List<Object?> get props => [ids, operation];
}

/// SSL certificate validation result model
class SSLCertificateValidation extends Equatable {
  final bool? isValid;
  final bool? isTrusted;
  final bool? isExpired;
  final bool? isSelfSigned;
  final int? daysUntilExpiry;
  final List<String>? errors;
  final List<String>? warnings;

  const SSLCertificateValidation({
    this.isValid,
    this.isTrusted,
    this.isExpired,
    this.isSelfSigned,
    this.daysUntilExpiry,
    this.errors,
    this.warnings,
  });

  factory SSLCertificateValidation.fromJson(Map<String, dynamic> json) {
    return SSLCertificateValidation(
      isValid: json['isValid'] as bool?,
      isTrusted: json['isTrusted'] as bool?,
      isExpired: json['isExpired'] as bool?,
      isSelfSigned: json['isSelfSigned'] as bool?,
      daysUntilExpiry: json['daysUntilExpiry'] as int?,
      errors: (json['errors'] as List?)?.map((e) => e as String).toList(),
      warnings: (json['warnings'] as List?)?.map((e) => e as String).toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'isValid': isValid,
      'isTrusted': isTrusted,
      'isExpired': isExpired,
      'isSelfSigned': isSelfSigned,
      'daysUntilExpiry': daysUntilExpiry,
      'errors': errors,
      'warnings': warnings,
    };
  }

  @override
  List<Object?> get props => [
        isValid,
        isTrusted,
        isExpired,
        isSelfSigned,
        daysUntilExpiry,
        errors,
        warnings
      ];
}

/// ACME account model (for Let's Encrypt)
