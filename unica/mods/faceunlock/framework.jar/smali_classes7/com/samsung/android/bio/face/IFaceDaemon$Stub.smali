.class public abstract Lcom/samsung/android/bio/face/IFaceDaemon$Stub;
.super Landroid/os/Binder;
.source "IFaceDaemon.java"

# interfaces
.implements Lcom/samsung/android/bio/face/IFaceDaemon;


# annotations
.annotation system Ldalvik/annotation/EnclosingClass;
    value = Lcom/samsung/android/bio/face/IFaceDaemon;
.end annotation

.annotation system Ldalvik/annotation/InnerClass;
    accessFlags = 0x409
    name = "Stub"
.end annotation

.annotation system Ldalvik/annotation/MemberClasses;
    value = {
        Lcom/samsung/android/bio/face/IFaceDaemon$Stub$Proxy;
    }
.end annotation


# static fields
.field static final blacklist TRANSACTION_authenticate:I = 0x1

.field static final blacklist TRANSACTION_cancelAuthentication:I = 0x2

.field static final blacklist TRANSACTION_cancelEnrollment:I = 0x4

.field static final blacklist TRANSACTION_cancelEnumeration:I = 0xf

.field static final blacklist TRANSACTION_closeHal:I = 0xa

.field static final blacklist TRANSACTION_createInputSurface:I = 0x12

.field static final blacklist TRANSACTION_enroll:I = 0x3

.field static final blacklist TRANSACTION_enumerate:I = 0xe

.field static final blacklist TRANSACTION_getAuthenticatorId:I = 0x7

.field static final blacklist TRANSACTION_init:I = 0xb

.field static final blacklist TRANSACTION_installTA:I = 0x15

.field static final blacklist TRANSACTION_openHal:I = 0x9

.field static final blacklist TRANSACTION_postEnroll:I = 0xc

.field static final blacklist TRANSACTION_preEnroll:I = 0x5

.field static final blacklist TRANSACTION_processFrontImage:I = 0x10

.field static final blacklist TRANSACTION_release:I = 0x13

.field static final blacklist TRANSACTION_releasePreviewSurface:I = 0x14

.field static final blacklist TRANSACTION_remove:I = 0x6

.field static final blacklist TRANSACTION_request:I = 0xd

.field static final blacklist TRANSACTION_setActiveGroup:I = 0x8

.field static final blacklist TRANSACTION_setPreviewTarget:I = 0x11


# direct methods
.method public constructor blacklist <init>()V
    .registers 2

    invoke-direct {p0}, Landroid/os/Binder;-><init>()V

    const-string v0, "com.samsung.android.bio.face.IFaceDaemon"

    invoke-virtual {p0, p0, v0}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->attachInterface(Landroid/os/IInterface;Ljava/lang/String;)V

    return-void
.end method

.method public static blacklist asInterface(Landroid/os/IBinder;)Lcom/samsung/android/bio/face/IFaceDaemon;
    .registers 3

    if-nez p0, :cond_4

    const/4 v0, 0x0

    return-object v0

    :cond_4
    const-string v0, "com.samsung.android.bio.face.IFaceDaemon"

    invoke-interface {p0, v0}, Landroid/os/IBinder;->queryLocalInterface(Ljava/lang/String;)Landroid/os/IInterface;

    move-result-object v0

    if-eqz v0, :cond_14

    instance-of v1, v0, Lcom/samsung/android/bio/face/IFaceDaemon;

    if-eqz v1, :cond_14

    move-object v1, v0

    check-cast v1, Lcom/samsung/android/bio/face/IFaceDaemon;

    return-object v1

    :cond_14
    new-instance v1, Lcom/samsung/android/bio/face/IFaceDaemon$Stub$Proxy;

    invoke-direct {v1, p0}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub$Proxy;-><init>(Landroid/os/IBinder;)V

    return-object v1
.end method

.method public static blacklist getDefaultImpl()Lcom/samsung/android/bio/face/IFaceDaemon;
    .registers 1

    sget-object v0, Lcom/samsung/android/bio/face/IFaceDaemon$Stub$Proxy;->sDefaultImpl:Lcom/samsung/android/bio/face/IFaceDaemon;

    return-object v0
.end method

.method public static blacklist getDefaultTransactionName(I)Ljava/lang/String;
    .registers 2

    packed-switch p0, :pswitch_data_50

    const/4 v0, 0x0

    return-object v0

    :pswitch_5
    const-string/jumbo v0, "installTA"

    return-object v0

    :pswitch_9
    const-string/jumbo v0, "releasePreviewSurface"

    return-object v0

    :pswitch_d
    const-string/jumbo v0, "release"

    return-object v0

    :pswitch_11
    const-string v0, "createInputSurface"

    return-object v0

    :pswitch_14
    const-string/jumbo v0, "setPreviewTarget"

    return-object v0

    :pswitch_18
    const-string/jumbo v0, "processFrontImage"

    return-object v0

    :pswitch_1c
    const-string v0, "cancelEnumeration"

    return-object v0

    :pswitch_1f
    const-string v0, "enumerate"

    return-object v0

    :pswitch_22
    const-string/jumbo v0, "request"

    return-object v0

    :pswitch_26
    const-string/jumbo v0, "postEnroll"

    return-object v0

    :pswitch_2a
    const-string/jumbo v0, "init"

    return-object v0

    :pswitch_2e
    const-string v0, "closeHal"

    return-object v0

    :pswitch_31
    const-string/jumbo v0, "openHal"

    return-object v0

    :pswitch_35
    const-string/jumbo v0, "setActiveGroup"

    return-object v0

    :pswitch_39
    const-string v0, "getAuthenticatorId"

    return-object v0

    :pswitch_3c
    const-string/jumbo v0, "remove"

    return-object v0

    :pswitch_40
    const-string/jumbo v0, "preEnroll"

    return-object v0

    :pswitch_44
    const-string v0, "cancelEnrollment"

    return-object v0

    :pswitch_47
    const-string v0, "enroll"

    return-object v0

    :pswitch_4a
    const-string v0, "cancelAuthentication"

    return-object v0

    :pswitch_4d
    const-string v0, "authenticate"

    return-object v0

    :pswitch_data_50
    .packed-switch 0x1
        :pswitch_4d
        :pswitch_4a
        :pswitch_47
        :pswitch_44
        :pswitch_40
        :pswitch_3c
        :pswitch_39
        :pswitch_35
        :pswitch_31
        :pswitch_2e
        :pswitch_2a
        :pswitch_26
        :pswitch_22
        :pswitch_1f
        :pswitch_1c
        :pswitch_18
        :pswitch_14
        :pswitch_11
        :pswitch_d
        :pswitch_9
        :pswitch_5
    .end packed-switch
.end method

.method public static blacklist setDefaultImpl(Lcom/samsung/android/bio/face/IFaceDaemon;)Z
    .registers 3

    sget-object v0, Lcom/samsung/android/bio/face/IFaceDaemon$Stub$Proxy;->sDefaultImpl:Lcom/samsung/android/bio/face/IFaceDaemon;

    if-nez v0, :cond_c

    if-eqz p0, :cond_a

    sput-object p0, Lcom/samsung/android/bio/face/IFaceDaemon$Stub$Proxy;->sDefaultImpl:Lcom/samsung/android/bio/face/IFaceDaemon;

    const/4 v0, 0x1

    return v0

    :cond_a
    const/4 v0, 0x0

    return v0

    :cond_c
    new-instance v0, Ljava/lang/IllegalStateException;

    const-string/jumbo v1, "setDefaultImpl() called twice"

    invoke-direct {v0, v1}, Ljava/lang/IllegalStateException;-><init>(Ljava/lang/String;)V

    throw v0
.end method


# virtual methods
.method public whitelist asBinder()Landroid/os/IBinder;
    .registers 1

    return-object p0
.end method

.method public blacklist getTransactionName(I)Ljava/lang/String;
    .registers 3

    invoke-static {p1}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->getDefaultTransactionName(I)Ljava/lang/String;

    move-result-object v0

    return-object v0
.end method

.method public whitelist onTransact(ILandroid/os/Parcel;Landroid/os/Parcel;I)Z
    .registers 21
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Landroid/os/RemoteException;
        }
    .end annotation

    move-object/from16 v6, p0

    move-object/from16 v7, p2

    move-object/from16 v8, p3

    const-string v9, "com.samsung.android.bio.face.IFaceDaemon"

    const/4 v10, 0x1

    packed-switch p1, :pswitch_data_1d0

    packed-switch p1, :pswitch_data_1d6

    invoke-super/range {p0 .. p4}, Landroid/os/Binder;->onTransact(ILandroid/os/Parcel;Landroid/os/Parcel;I)Z

    move-result v0

    return v0

    :pswitch_14
    invoke-virtual {v8, v9}, Landroid/os/Parcel;->writeString(Ljava/lang/String;)V

    return v10

    :pswitch_18
    invoke-virtual {v7, v9}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readRawFileDescriptor()Ljava/io/FileDescriptor;

    move-result-object v0

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readLong()J

    move-result-wide v1

    invoke-virtual {v6, v0, v1, v2}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->installTA(Ljava/io/FileDescriptor;J)I

    move-result v3

    invoke-virtual/range {p3 .. p3}, Landroid/os/Parcel;->writeNoException()V

    invoke-virtual {v8, v3}, Landroid/os/Parcel;->writeInt(I)V

    return v10

    :pswitch_2e
    invoke-virtual {v7, v9}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V

    invoke-virtual/range {p0 .. p0}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->releasePreviewSurface()I

    move-result v0

    invoke-virtual/range {p3 .. p3}, Landroid/os/Parcel;->writeNoException()V

    invoke-virtual {v8, v0}, Landroid/os/Parcel;->writeInt(I)V

    return v10

    :pswitch_3c
    invoke-virtual {v7, v9}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readInt()I

    move-result v0

    invoke-virtual {v6, v0}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->release(I)I

    move-result v1

    invoke-virtual/range {p3 .. p3}, Landroid/os/Parcel;->writeNoException()V

    invoke-virtual {v8, v1}, Landroid/os/Parcel;->writeInt(I)V

    return v10

    :pswitch_4e
    invoke-virtual {v7, v9}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readInt()I

    move-result v0

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readInt()I

    move-result v1

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readInt()I

    move-result v2

    invoke-virtual {v6, v0, v1, v2}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->createInputSurface(III)Landroid/os/IBinder;

    move-result-object v3

    invoke-virtual/range {p3 .. p3}, Landroid/os/Parcel;->writeNoException()V

    invoke-virtual {v8, v3}, Landroid/os/Parcel;->writeStrongBinder(Landroid/os/IBinder;)V

    return v10

    :pswitch_68
    invoke-virtual {v7, v9}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readStrongBinder()Landroid/os/IBinder;

    move-result-object v0

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readInt()I

    move-result v1

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readInt()I

    move-result v2

    invoke-virtual {v6, v0, v1, v2}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->setPreviewTarget(Landroid/os/IBinder;II)I

    move-result v3

    invoke-virtual/range {p3 .. p3}, Landroid/os/Parcel;->writeNoException()V

    invoke-virtual {v8, v3}, Landroid/os/Parcel;->writeInt(I)V

    return v10

    :pswitch_82
    invoke-virtual {v7, v9}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->createByteArray()[B

    move-result-object v11

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readInt()I

    move-result v12

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readInt()I

    move-result v13

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readInt()I

    move-result v14

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readInt()I

    move-result v15

    move-object/from16 v0, p0

    move-object v1, v11

    move v2, v12

    move v3, v13

    move v4, v14

    move v5, v15

    invoke-virtual/range {v0 .. v5}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->processFrontImage([BIIII)I

    move-result v0

    invoke-virtual/range {p3 .. p3}, Landroid/os/Parcel;->writeNoException()V

    invoke-virtual {v8, v0}, Landroid/os/Parcel;->writeInt(I)V

    return v10

    :pswitch_ab
    invoke-virtual {v7, v9}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V

    invoke-virtual/range {p0 .. p0}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->cancelEnumeration()I

    move-result v0

    invoke-virtual/range {p3 .. p3}, Landroid/os/Parcel;->writeNoException()V

    invoke-virtual {v8, v0}, Landroid/os/Parcel;->writeInt(I)V

    return v10

    :pswitch_b9
    invoke-virtual {v7, v9}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V

    invoke-virtual/range {p0 .. p0}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->enumerate()I

    move-result v0

    invoke-virtual/range {p3 .. p3}, Landroid/os/Parcel;->writeNoException()V

    invoke-virtual {v8, v0}, Landroid/os/Parcel;->writeInt(I)V

    return v10

    :pswitch_c7
    invoke-virtual {v7, v9}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readInt()I

    move-result v0

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->createByteArray()[B

    move-result-object v1

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readInt()I

    move-result v2

    if-gez v2, :cond_da

    const/4 v3, 0x0

    goto :goto_dc

    :cond_da
    new-array v3, v2, [B

    :goto_dc
    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readInt()I

    move-result v4

    invoke-virtual {v6, v0, v1, v3, v4}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->request(I[B[BI)I

    move-result v5

    invoke-virtual/range {p3 .. p3}, Landroid/os/Parcel;->writeNoException()V

    invoke-virtual {v8, v5}, Landroid/os/Parcel;->writeInt(I)V

    invoke-virtual {v8, v3}, Landroid/os/Parcel;->writeByteArray([B)V

    return v10

    :pswitch_ee
    invoke-virtual {v7, v9}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V

    invoke-virtual/range {p0 .. p0}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->postEnroll()I

    move-result v0

    invoke-virtual/range {p3 .. p3}, Landroid/os/Parcel;->writeNoException()V

    invoke-virtual {v8, v0}, Landroid/os/Parcel;->writeInt(I)V

    return v10

    :pswitch_fc
    invoke-virtual {v7, v9}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readStrongBinder()Landroid/os/IBinder;

    move-result-object v0

    invoke-static {v0}, Lcom/samsung/android/bio/face/IFaceDaemonCallback$Stub;->asInterface(Landroid/os/IBinder;)Lcom/samsung/android/bio/face/IFaceDaemonCallback;

    move-result-object v0

    invoke-virtual {v6, v0}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->init(Lcom/samsung/android/bio/face/IFaceDaemonCallback;)V

    invoke-virtual/range {p3 .. p3}, Landroid/os/Parcel;->writeNoException()V

    return v10

    :pswitch_10e
    invoke-virtual {v7, v9}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V

    invoke-virtual/range {p0 .. p0}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->closeHal()I

    move-result v0

    invoke-virtual/range {p3 .. p3}, Landroid/os/Parcel;->writeNoException()V

    invoke-virtual {v8, v0}, Landroid/os/Parcel;->writeInt(I)V

    return v10

    :pswitch_11c
    invoke-virtual {v7, v9}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V

    invoke-virtual/range {p0 .. p0}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->openHal()J

    move-result-wide v0

    invoke-virtual/range {p3 .. p3}, Landroid/os/Parcel;->writeNoException()V

    invoke-virtual {v8, v0, v1}, Landroid/os/Parcel;->writeLong(J)V

    return v10

    :pswitch_12a
    invoke-virtual {v7, v9}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readInt()I

    move-result v0

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->createByteArray()[B

    move-result-object v1

    invoke-virtual {v6, v0, v1}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->setActiveGroup(I[B)I

    move-result v2

    invoke-virtual/range {p3 .. p3}, Landroid/os/Parcel;->writeNoException()V

    invoke-virtual {v8, v2}, Landroid/os/Parcel;->writeInt(I)V

    return v10

    :pswitch_140
    invoke-virtual {v7, v9}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V

    invoke-virtual/range {p0 .. p0}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->getAuthenticatorId()J

    move-result-wide v0

    invoke-virtual/range {p3 .. p3}, Landroid/os/Parcel;->writeNoException()V

    invoke-virtual {v8, v0, v1}, Landroid/os/Parcel;->writeLong(J)V

    return v10

    :pswitch_14e
    invoke-virtual {v7, v9}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readInt()I

    move-result v0

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readInt()I

    move-result v1

    invoke-virtual {v6, v0, v1}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->remove(II)I

    move-result v2

    invoke-virtual/range {p3 .. p3}, Landroid/os/Parcel;->writeNoException()V

    invoke-virtual {v8, v2}, Landroid/os/Parcel;->writeInt(I)V

    return v10

    :pswitch_164
    invoke-virtual {v7, v9}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V

    invoke-virtual/range {p0 .. p0}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->preEnroll()J

    move-result-wide v0

    invoke-virtual/range {p3 .. p3}, Landroid/os/Parcel;->writeNoException()V

    invoke-virtual {v8, v0, v1}, Landroid/os/Parcel;->writeLong(J)V

    return v10

    :pswitch_172
    invoke-virtual {v7, v9}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V

    invoke-virtual/range {p0 .. p0}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->cancelEnrollment()I

    move-result v0

    invoke-virtual/range {p3 .. p3}, Landroid/os/Parcel;->writeNoException()V

    invoke-virtual {v8, v0}, Landroid/os/Parcel;->writeInt(I)V

    return v10

    :pswitch_180
    invoke-virtual {v7, v9}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->createByteArray()[B

    move-result-object v0

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readInt()I

    move-result v1

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readInt()I

    move-result v2

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readInt()I

    move-result v3

    invoke-virtual {v6, v0, v1, v2, v3}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->enroll([BIII)I

    move-result v4

    invoke-virtual/range {p3 .. p3}, Landroid/os/Parcel;->writeNoException()V

    invoke-virtual {v8, v4}, Landroid/os/Parcel;->writeInt(I)V

    return v10

    :pswitch_19e
    invoke-virtual {v7, v9}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V

    invoke-virtual/range {p0 .. p0}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->cancelAuthentication()I

    move-result v0

    invoke-virtual/range {p3 .. p3}, Landroid/os/Parcel;->writeNoException()V

    invoke-virtual {v8, v0}, Landroid/os/Parcel;->writeInt(I)V

    return v10

    :pswitch_1ac
    invoke-virtual {v7, v9}, Landroid/os/Parcel;->enforceInterface(Ljava/lang/String;)V

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readLong()J

    move-result-wide v11

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readInt()I

    move-result v13

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->readInt()I

    move-result v14

    invoke-virtual/range {p2 .. p2}, Landroid/os/Parcel;->createByteArray()[B

    move-result-object v15

    move-object/from16 v0, p0

    move-wide v1, v11

    move v3, v13

    move v4, v14

    move-object v5, v15

    invoke-virtual/range {v0 .. v5}, Lcom/samsung/android/bio/face/IFaceDaemon$Stub;->authenticate(JII[B)I

    move-result v0

    invoke-virtual/range {p3 .. p3}, Landroid/os/Parcel;->writeNoException()V

    invoke-virtual {v8, v0}, Landroid/os/Parcel;->writeInt(I)V

    return v10

    :pswitch_data_1d0
    .packed-switch 0x5f4e5446
        :pswitch_14
    .end packed-switch

    :pswitch_data_1d6
    .packed-switch 0x1
        :pswitch_1ac
        :pswitch_19e
        :pswitch_180
        :pswitch_172
        :pswitch_164
        :pswitch_14e
        :pswitch_140
        :pswitch_12a
        :pswitch_11c
        :pswitch_10e
        :pswitch_fc
        :pswitch_ee
        :pswitch_c7
        :pswitch_b9
        :pswitch_ab
        :pswitch_82
        :pswitch_68
        :pswitch_4e
        :pswitch_3c
        :pswitch_2e
        :pswitch_18
    .end packed-switch
.end method
