import 'package:flutter/material.dart';

class ImageCreditsScreen extends StatelessWidget {
  const ImageCreditsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Image credits')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Representative photos from Wikimedia Commons. Files are unchanged; display cropped to fit.',
        ),
        const SizedBox(height: 16),
        for (final credit in _credits)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    credit['title']!,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(credit['credit']!),
                  const SizedBox(height: 8),
                  SelectableText(credit['source']!),
                  const SizedBox(height: 8),
                  SelectableText(credit['license']!),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

const _credits = [
  {
    "title": "Cotton Lawn Suit",
    "credit": "Bhaiyaji Smile 123 - CC BY-SA 4.0",
    "source": "https://commons.wikimedia.org/wiki/File:Kurti_cloth_01.jpg",
    "license": "https://creativecommons.org/licenses/by-sa/4.0/",
  },
  {
    "title": "Men's Kurta",
    "credit": "Wybe - CC BY-SA 3.0",
    "source": "https://commons.wikimedia.org/wiki/File:Kurta.jpg",
    "license": "https://creativecommons.org/licenses/by-sa/3.0/",
  },
  {
    "title": "Leather Sandals",
    "credit": "Dnshitobu - CC BY-SA 4.0",
    "source": "https://commons.wikimedia.org/wiki/File:Leather_sandals.jpg",
    "license": "https://creativecommons.org/licenses/by-sa/4.0/",
  },
  {
    "title": "Wireless Earbuds",
    "credit": "ScribblingGeek - CC BY-SA 4.0",
    "source":
        "https://commons.wikimedia.org/wiki/File:Jabra_True_Wireless_Earbuds_Lineup_%28Sep_2023%29.jpg",
    "license": "https://creativecommons.org/licenses/by-sa/4.0/",
  },
  {
    "title": "Power Bank 10000 mAh",
    "credit": "Hussein Adam Hussein (Commons user: حسين ادم حسين) - CC0 1.0",
    "source": "https://commons.wikimedia.org/wiki/File:IMG_of_power_bank.jpg",
    "license": "https://creativecommons.org/publicdomain/zero/1.0/",
  },
  {
    "title": "Bluetooth Speaker",
    "credit": "Tom Swinnen - CC0 1.0",
    "source":
        "https://commons.wikimedia.org/wiki/File:Audio-blur-close-up-1034653.jpg",
    "license": "https://creativecommons.org/publicdomain/zero/1.0/",
  },
  {
    "title": "Basmati Rice 5 kg",
    "credit": "Quinn Dombrowski - CC BY-SA 2.0",
    "source":
        "https://commons.wikimedia.org/wiki/File:Basmati_rice_%282256208947%29.jpg",
    "license": "https://creativecommons.org/licenses/by-sa/2.0/",
  },
  {
    "title": "Green Tea 100 bags",
    "credit":
        "Korea.net / Korean Culture and Information Service - CC BY-SA 2.0",
    "source": "https://commons.wikimedia.org/wiki/File:Green_tea_1.jpg",
    "license": "https://creativecommons.org/licenses/by-sa/2.0/",
  },
];
