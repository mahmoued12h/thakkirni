// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
/// Strict metadata models for Quran recitation audio responses.
class QuranReciter {
  const QuranReciter({required this.id, required this.name, required this.qiraat, this.style});
  final int id;
  final String name;
  final String qiraat;
  final String? style;

  factory QuranReciter.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as num?)?.toInt();
    if (id == null || id <= 0) throw const FormatException('Invalid reciter ID.');
    final translated = json['translated_name'];
    final translatedName = translated is Map ? translated['name']?.toString() : null;
    final name = (translatedName == null || translatedName.isEmpty) ? json['name']?.toString() : translatedName;
    if (name == null || name.trim().isEmpty) throw const FormatException('Reciter name is missing.');
    String nested(String key) { final value = json[key]; return value is Map ? value['name']?.toString() ?? '' : ''; }
    return QuranReciter(id:id,name:name,qiraat:nested('qirat'),style:nested('style').isEmpty?null:nested('style'));
  }
}

class QuranChapterAudio {
  const QuranChapterAudio({required this.audioUrl,required this.reciterId,required this.reciterName,required this.chapterNumber,this.fileSizeBytes,this.format});
  final Uri audioUrl;
  final int reciterId;
  final String reciterName;
  final int chapterNumber;
  final int? fileSizeBytes;
  final String? format;

  factory QuranChapterAudio.fromJson(Map<String,dynamic> json,{required int reciterId,required String reciterName,required int chapterNumber}) {
    if(reciterId<=0||chapterNumber<1||chapterNumber>114) throw const FormatException('Invalid reciter or chapter.');
    final uri=Uri.tryParse(json['audio_url']?.toString()??'');
    if(uri==null||uri.scheme!='https'||uri.host.isEmpty) throw const FormatException('Audio URL must use HTTPS.');
    final rawSize=json['file_size'];
    final size=rawSize==null?null:(rawSize as num?)?.toInt();
    if(rawSize!=null&&(size==null||size<0)) throw const FormatException('Invalid audio file size.');
    final rawFormat=json['format']?.toString().trim().toLowerCase();
    return QuranChapterAudio(audioUrl:uri,reciterId:reciterId,reciterName:reciterName,chapterNumber:chapterNumber,fileSizeBytes:size,format:rawFormat==null||rawFormat.isEmpty?null:rawFormat);
  }
}
