class VideoItem {
  final String id;
  final String thumbnailUrl;
  final String videoUrl;
  final String title;

  VideoItem({
    required this.id,
    required this.thumbnailUrl,
    required this.videoUrl,
    required this.title,
  });
}

final List<VideoItem> sampleVideos = [
  VideoItem(
    id: '1',
    thumbnailUrl: 'https://images.pexels.com/videos/36061762/pexels-photo-36061762.jpeg?auto=compress&cs=tinysrgb&fit=crop&h=1200&w=630',
    videoUrl: 'https://videos.pexels.com/video-files/36061762/15293306_360_640_30fps.mp4',
    title: 'By Nicholaus Choi',
  ),
  VideoItem(
    id: '2',
    thumbnailUrl: 'https://images.pexels.com/videos/27645391/mikaeri-no-taki-27645391.jpeg?auto=compress&cs=tinysrgb&fit=crop&h=1200&w=630',
    videoUrl: 'https://videos.pexels.com/video-files/27645391/12193618_360_640_60fps.mp4',
    title: 'By Kensei I',
  ),
  VideoItem(
    id: '3',
    thumbnailUrl: 'https://images.pexels.com/videos/16911889/relaxing-sound-of-running-water-16911889.jpeg?auto=compress&cs=tinysrgb&fit=crop&h=1200&w=630',
    videoUrl: 'https://videos.pexels.com/video-files/16911889/16911889-hd_720_1280_60fps.mp4',
    title: 'By Huu Huynh',
  ),
];
