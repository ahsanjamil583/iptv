
class MoviesSeriesSearchDataDetailModel{
  String? type;
  int? index;
  String? categoryName;
  String? categoryId;
  String? name;
  String? streamId;
  String? extension;
  String? logo;
  String? rating;
  var videoAllDetail;

  MoviesSeriesSearchDataDetailModel(
      {
        this.categoryName,
        this.categoryId,
        this.name,
        this.streamId,
        this.extension,
        this.logo,
        this.rating,
        this.videoAllDetail,
        this.type,
        this.index,
      }
      );

}