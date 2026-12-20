#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, KALanguage) {
    KALanguageZhHans = 0,
    KALanguageEnglish = 1,
};

FOUNDATION_EXPORT NSNotificationName const KALanguageDidChangeNotification;

@interface KACopy : NSObject
+ (void)loadPreference;
+ (KALanguage)language;
+ (BOOL)isEnglish;
+ (void)setLanguage:(KALanguage)language persist:(BOOL)persist;
+ (NSString *)text:(NSString *)key;
+ (NSString *)format:(NSString *)key, ...;
@end

NSString *KAText(NSString *key);
