#import <Foundation/Foundation.h>

@interface ResourceImporter : NSObject
+ (BOOL)install:(NSURL *)archive documents:(NSURL *)documents
       progress:(void (^)(double))progress error:(NSError **)error;
@end
