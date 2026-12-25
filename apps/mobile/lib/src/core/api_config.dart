const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:3000/api/v1/',
);

String get normalizedApiBaseUrl =>
    apiBaseUrl.endsWith('/') ? apiBaseUrl : '$apiBaseUrl/';
