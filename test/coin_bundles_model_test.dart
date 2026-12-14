import 'package:flutter_test/flutter_test.dart';
import 'package:gaby_talk/views/coins/coins_store_screen.dart';

void main() {
  test('CoinBundlesApiData parses wallet_balance and bundles from API', () {
    final json = <String, dynamic>{
      'status': true,
      'wallet_balance': 300,
      'bundles': [
        {
          'id': 1,
          'title': '1,500 Coins',
          'coins': 1500,
          'price': 1,
          'badge': '',
          'subtitle': '',
        },
        {
          'id': 2,
          'title': '9,000 Coins',
          'coins': 9000,
          'price': 580,
          'badge': 'POPULAR',
          'subtitle': '',
        },
        {
          'id': 3,
          'title': '16,000 Coins',
          'coins': 16000,
          'price': 999,
          'badge': 'BEST VALUE',
          'subtitle': 'Maximum savings for continuous calling',
        },
      ],
    };

    final parsed = CoinBundlesApiData.fromJson(json);

    expect(parsed.walletBalance, 300);
    expect(parsed.bundles, hasLength(3));

    expect(parsed.bundles[0].id, 1);
    expect(parsed.bundles[0].displayTitle, '1,500 Coins');
    expect(parsed.bundles[0].coins, 1500);
    expect(parsed.bundles[0].priceRupees, 1);
    expect(parsed.bundles[0].badgeText, isNull);
    expect(parsed.bundles[0].subtitle, isNull);

    expect(parsed.bundles[1].badgeText, 'POPULAR');
    expect(parsed.bundles[1].priceRupees, 580);

    expect(parsed.bundles[2].badgeText, 'BEST VALUE');
    expect(
      parsed.bundles[2].subtitle,
      'Maximum savings for continuous calling',
    );
  });
}
