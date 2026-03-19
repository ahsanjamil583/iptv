
class LiveTvSearchDataDetailModel{
  String? type;
  int? index;
  String? categoryName;
  String? categoryId;
  String? name;
  String? streamId;
  String? logo;
  String? epgChannelId;


  String? m3uPlayUrl;
  String? httpReferrer;
  String? httpUserAgent;

  LiveTvSearchDataDetailModel(
      {
        this.type,
        this.index,
        this.categoryName,
        this.categoryId,
        this.name,
        this.streamId,
        this.logo,
        this.epgChannelId,
        this.m3uPlayUrl,
        this.httpReferrer,
        this.httpUserAgent,
      }
      );

}