import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class LoadingSearch extends StatelessWidget {
  const LoadingSearch({super.key});

  @override
  Widget build(BuildContext context) {
    // final width = MediaQuery.sizeOf(context).width;
    // final itemWidth = width * 0.4;
    // final itemHeight = itemWidth * 1.5;

    // return SizedBox(
    //   //   height: itemHeight + 20,
    //   child: GridView.builder(
    //     shrinkWrap: true,
    //     physics: const NeverScrollableScrollPhysics(),
    //     padding: const EdgeInsets.all(12),
    //     itemCount: 4,
    //     gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
    //       maxCrossAxisExtent: 220,
    //       mainAxisSpacing: 12,
    //       crossAxisSpacing: 12,
    //       childAspectRatio: 0.68,
    //     ),
    //     itemBuilder: (context, index) {
    //       return Shimmer.fromColors(
    //         baseColor: Colors.grey.shade300,
    //         highlightColor: Colors.grey.shade100,
    //         child: Container(
    //           decoration: BoxDecoration(
    //             color: Colors.white,
    //             borderRadius: BorderRadius.circular(20),
    //           ),
    //         ),
    //       );
    //     },
    //   ),
    // );

    return ListView.separated(
      shrinkWrap: true,
      itemBuilder: (context, index) {
        return Container(
          margin: EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              Shimmer.fromColors(
                baseColor: Colors.grey.shade300,
                highlightColor: Colors.grey.shade100,
                child: Container(
                  height: 120,
                  width: 80,
                  decoration: BoxDecoration(
                    color: Colors.white,
                  //  borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Shimmer.fromColors(
                      baseColor: Colors.grey.shade300,
                      highlightColor: Colors.grey.shade100,
                      child: Container(
                        width: double.infinity,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Colors.white,
                        //  borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    SizedBox( height: 20),
                    Shimmer.fromColors(
                      baseColor: Colors.grey.shade300,
                      highlightColor: Colors.grey.shade100,
                      child: Container(
                        width: double.infinity,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Colors.white,
                        //  borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
      separatorBuilder: (context, index) => Divider(),
      itemCount: 20,
    );
  }
}
