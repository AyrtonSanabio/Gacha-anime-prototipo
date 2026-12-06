#import "ResourceImporter.h"
#import <CommonCrypto/CommonDigest.h>
#include "unzip/unzip.h"
#include <array>
#include <cstdio>

using namespace cocos2d;

static BOOL importError(NSError **error, NSString *message) {
    if (error) *error = [NSError errorWithDomain:@"GachaResourceImport" code:1
        userInfo:@{NSLocalizedDescriptionKey: message}];
    return NO;
}

struct ArchiveGuard {
    unzFile value;
    ~ArchiveGuard() { if (value) unzClose(value); }
};

@implementation ResourceImporter
+ (BOOL)install:(NSURL *)archive documents:(NSURL *)documents
       progress:(void (^)(double))progress error:(NSError **)error {
    ArchiveGuard zip = {unzOpen64(archive.fileSystemRepresentation)};
    if (!zip.value) return importError(error, @"Não foi possível abrir o pacote de recursos.");
    unz_global_info64 global = {};
    if (unzGetGlobalInfo64(zip.value, &global) != UNZ_OK || global.number_entry > 20000)
        return importError(error, @"O pacote contém uma quantidade inesperada de arquivos.");
    if (unzLocateFile(zip.value, "gacha-resources.json", 1) != UNZ_OK)
        return importError(error, @"Este ZIP não é um pacote de recursos do jogo.");
    unz_file_info64 info = {};
    if (unzGetCurrentFileInfo64(zip.value, &info, nullptr, 0, nullptr, 0, nullptr, 0) != UNZ_OK ||
        info.uncompressed_size == 0 || info.uncompressed_size > 2 * 1024 * 1024)
        return importError(error, @"O manifesto do pacote é inválido.");
    if (unzOpenCurrentFile(zip.value) != UNZ_OK) return importError(error, @"Manifesto ilegível.");
    NSMutableData *metadata = [NSMutableData dataWithLength:(NSUInteger)info.uncompressed_size];
    NSUInteger offset = 0;
    while (offset < metadata.length) {
        int count = unzReadCurrentFile(zip.value, (char *)metadata.mutableBytes + offset,
            (unsigned int)(metadata.length - offset));
        if (count <= 0) break;
        offset += count;
    }
    int metadataResult = unzCloseCurrentFile(zip.value);
    if (offset != metadata.length || metadataResult != UNZ_OK)
        return importError(error, @"O manifesto está incompleto.");
    NSDictionary *manifest = [NSJSONSerialization JSONObjectWithData:metadata options:0 error:nil];
    if (![manifest isKindOfClass:[NSDictionary class]] ||
        ![manifest[@"format"] isKindOfClass:[NSNumber class]] || [manifest[@"format"] integerValue] != 1 ||
        ![manifest[@"file_count"] isKindOfClass:[NSNumber class]] ||
        ![manifest[@"unpacked_bytes"] isKindOfClass:[NSNumber class]] ||
        ![manifest[@"files"] isKindOfClass:[NSDictionary class]])
        return importError(error, @"Formato do pacote não reconhecido.");
    NSDictionary *files = manifest[@"files"];
    unsigned long long total = [manifest[@"unpacked_bytes"] unsignedLongLongValue];
    if (files.count == 0 || files.count > 15000 || files.count != [manifest[@"file_count"] unsignedIntegerValue] ||
        total == 0 || total > 3ULL * 1024 * 1024 * 1024)
        return importError(error, @"O tamanho do pacote é inválido.");
    NSFileManager *manager = NSFileManager.defaultManager;
    NSURL *staging = [documents URLByAppendingPathComponent:@".gacha-import" isDirectory:YES];
    [manager removeItemAtURL:staging error:nil];
    if (![manager createDirectoryAtURL:staging withIntermediateDirectories:YES attributes:nil error:error]) return NO;
    unsigned long long extracted = 0;
    NSUInteger finished = 0;
    for (NSString *name in [files.allKeys sortedArrayUsingSelector:@selector(compare:)]) {
        @autoreleasepool {
            if (![name isKindOfClass:[NSString class]] || ![name hasPrefix:@"res/"] ||
                [name containsString:@"\\"] || [name containsString:@":"] ||
                [name.pathComponents containsObject:@".."] || [name.pathComponents containsObject:@"."] ||
                [name rangeOfCharacterFromSet:NSCharacterSet.controlCharacterSet].location != NSNotFound)
                return importError(error, @"Caminho de arquivo inválido no pacote.");
            NSDictionary *entry = files[name];
            if (![entry isKindOfClass:[NSDictionary class]] || ![entry[@"size"] isKindOfClass:[NSNumber class]] ||
                ![entry[@"sha256"] isKindOfClass:[NSString class]])
                return importError(error, @"Registro de recurso inválido.");
            unsigned long long expected = [entry[@"size"] unsignedLongLongValue];
            if (expected > 128ULL * 1024 * 1024 || extracted + expected > total)
                return importError(error, @"Recurso maior que o permitido.");
            if (unzLocateFile(zip.value, name.UTF8String, 1) != UNZ_OK ||
                unzGetCurrentFileInfo64(zip.value, &info, nullptr, 0, nullptr, 0, nullptr, 0) != UNZ_OK ||
                info.uncompressed_size != expected || ((info.external_fa >> 16) & 0170000) == 0120000)
                return importError(error, @"Um recurso está ausente ou inválido.");
            NSURL *target = [staging URLByAppendingPathComponent:name];
            NSString *prefix = [staging.path stringByAppendingString:@"/"];
            if (![target.path.stringByStandardizingPath hasPrefix:prefix])
                return importError(error, @"Recurso fora do destino autorizado.");
            if (![manager createDirectoryAtURL:target.URLByDeletingLastPathComponent
                withIntermediateDirectories:YES attributes:nil error:error]) return NO;
            if (unzOpenCurrentFile(zip.value) != UNZ_OK) return importError(error, @"Não foi possível ler um recurso.");
            FILE *output = fopen(target.fileSystemRepresentation, "wb");
            if (!output) { unzCloseCurrentFile(zip.value); return importError(error, @"Sem espaço para importar os recursos."); }
            CC_SHA256_CTX hash; CC_SHA256_Init(&hash);
            std::array<unsigned char, 65536> buffer;
            unsigned long long written = 0;
            int count = 0; BOOL valid = YES;
            while ((count = unzReadCurrentFile(zip.value, buffer.data(), (unsigned int)buffer.size())) > 0) {
                if (written + count > expected || fwrite(buffer.data(), 1, count, output) != (size_t)count) { valid = NO; break; }
                CC_SHA256_Update(&hash, buffer.data(), count); written += count;
            }
            int closeResult = fclose(output);
            int archiveResult = unzCloseCurrentFile(zip.value);
            unsigned char digest[CC_SHA256_DIGEST_LENGTH]; CC_SHA256_Final(digest, &hash);
            NSMutableString *hex = [NSMutableString stringWithCapacity:64];
            for (unsigned char byte : digest) [hex appendFormat:@"%02x", byte];
            if (!valid || count < 0 || closeResult || archiveResult != UNZ_OK || written != expected ||
                ![hex isEqualToString:entry[@"sha256"]])
                return importError(error, @"Falha na verificação de um recurso. O pacote anterior foi preservado.");
            extracted += written; finished++;
            if (progress && (finished % 20 == 0 || finished == files.count)) progress((double)extracted / total);
        }
    }
    if (extracted != total) return importError(error, @"Tamanho final diferente do manifesto.");
    NSURL *incoming = [staging URLByAppendingPathComponent:@"res" isDirectory:YES];
    if (![manager fileExistsAtPath:[incoming URLByAppendingPathComponent:@"hud"].path])
        return importError(error, @"O pacote não contém as imagens do jogo.");
    if (![metadata writeToURL:[incoming URLByAppendingPathComponent:@"gacha-resources.json"] options:NSDataWritingAtomic error:error]) return NO;
    NSURL *installed = [documents URLByAppendingPathComponent:@"res" isDirectory:YES];
    NSURL *backup = [documents URLByAppendingPathComponent:@".gacha-res-previous" isDirectory:YES];
    [manager removeItemAtURL:backup error:nil];
    BOOL hadPrevious = [manager fileExistsAtPath:installed.path];
    if (hadPrevious && ![manager moveItemAtURL:installed toURL:backup error:error]) return NO;
    if (![manager moveItemAtURL:incoming toURL:installed error:error]) {
        if (hadPrevious) [manager moveItemAtURL:backup toURL:installed error:nil];
        return NO;
    }
    [manager removeItemAtURL:backup error:nil];
    [manager removeItemAtURL:staging error:nil];
    return YES;
}
@end
