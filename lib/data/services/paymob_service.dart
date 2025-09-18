import 'dart:convert';
import 'package:http/http.dart' as http;

class PayMobService {
  static const String apiKey =
      "ZXlKaGJHY2lPaUpJVXpVeE1pSXNJblI1Y0NJNklrcFhWQ0o5LmV5SmpiR0Z6Y3lJNklrMWxjbU5vWVc1MElpd2ljSEp2Wm1sc1pWOXdheUk2TVRBM05qQTBNU3dpYm1GdFpTSTZJbWx1YVhScFlXd2lmUS5ZY2ZkVlZIUTNmRVFRbzJhSU95WG9JVGlTN3MxLUZrTHVJVjVzZW1icGVuWmx3YlFhdHFKSV9mak1lbjVlSm5idDVmakJUbHRxWXFkQjNfZ1M2WGI1Zw==";
  static const String baseUrl = "https://accept.paymob.com/api";

  // Integration IDs
  static const String cardIntegrationId = "5274057";
  static const String walletIntegrationId = "5274063";

  /// 1. Get Auth Token
  static Future<String> getAuthToken() async {
    final response = await http.post(
      Uri.parse("$baseUrl/auth/tokens"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"api_key": apiKey}),
    );
    return jsonDecode(response.body)["token"];
  }

  /// 2. Create Order
  static Future<int> createOrder(String token, int amount) async {
    final response = await http.post(
      Uri.parse("$baseUrl/ecommerce/orders"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "auth_token": token,
        "amount_cents": amount.toString(),
        "currency": "EGP",
        "delivery_needed": "false",
        "items": [],
      }),
    );
    return jsonDecode(response.body)["id"];
  }

  /// 3. Get Payment Key
  static Future<String> getPaymentKey({
    required String token,
    required int orderId,
    required int amount,
    required String email,
    required String name,
    required String phone,
    required String address,
    required bool isWallet,
  }) async {
    final integrationId =
        isWallet ? walletIntegrationId : cardIntegrationId;

    final response = await http.post(
      Uri.parse("$baseUrl/acceptance/payment_keys"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "auth_token": token,
        "amount_cents": amount.toString(),
        "expiration": 3600,
        "order_id": orderId,
        "billing_data": {
          "apartment": "NA",
          "email": email,
          "floor": "NA",
          "first_name": name.split(" ").first,
          "street": address,
          "building": "NA",
          "phone_number": phone.startsWith("+2") ? phone : "+2$phone",
          "shipping_method": "NA",
          "postal_code": "NA",
          "city": "Cairo",
          "country": "EG",
          "last_name": name.split(" ").last,
          "state": "NA"
        },
        "currency": "EGP",
        "integration_id": integrationId,
      }),
    );

    final body = jsonDecode(response.body);
    if (body["token"] == null) {
      throw Exception("Failed to get payment key: ${response.body}");
    }
    return body["token"];
  }

  /// 4. Pay with Wallet (يرجع redirect_url أو iframe_redirection_url)
  static Future<String> payWithWallet({
    required String paymentKey,
    required String walletNumber,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/acceptance/payments/pay"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "source": {"identifier": walletNumber, "subtype": "WALLET"},
        "payment_token": paymentKey,
      }),
    );

    final body = jsonDecode(response.body);

    if (body["redirect_url"] != null) {
      return body["redirect_url"];
    } else if (body["iframe_redirection_url"] != null) {
      return body["iframe_redirection_url"];
    } else {
      throw Exception("Wallet URL not found in response: ${response.body}");
    }
  }
}
