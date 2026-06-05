import 'package:flutter/material.dart';
import '../../models/show.dart';
import '../widgets/tv_card.dart';
import 'playlist_screen.dart';

class ShowDetailScreen extends StatelessWidget {
  final Show show;

  const ShowDetailScreen({Key? key, required this.show}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(show.name),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Seasons',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 20),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2, // Bigger cards
                  childAspectRatio: 16 / 9,
                  crossAxisSpacing: 30,
                  mainAxisSpacing: 30,
                ),
                itemCount: show.seasons.length,
                itemBuilder: (context, index) {
                  final season = show.seasons[index];
                  return TvCard(
                    title: season.name,
                    imageUrl: season.thumbnail,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PlaylistScreen(playlist: season),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
