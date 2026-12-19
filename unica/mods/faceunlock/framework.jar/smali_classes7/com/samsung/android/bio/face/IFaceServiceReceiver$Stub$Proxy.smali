.class Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub$Proxy;
.super Ljava/lang/Object;
.source "IFaceServiceReceiver.java"

# interfaces
.implements Lcom/samsung/android/bio/face/IFaceServiceReceiver;


# annotations
.annotation system Ldalvik/annotation/EnclosingClass;
    value = Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub;
.end annotation

.annotation system Ldalvik/annotation/InnerClass;
    accessFlags = 0xa
    name = "Proxy"
.end annotation


# static fields
.field public static blacklist sDefaultImpl:Lcom/samsung/android/bio/face/IFaceServiceReceiver;


# instance fields
.field private blacklist mRemote:Landroid/os/IBinder;


# direct methods
.method constructor blacklist <init>(Landroid/os/IBinder;)V
    .registers 2

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    iput-object p1, p0, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub$Proxy;->mRemote:Landroid/os/IBinder;

    return-void
.end method


# virtual methods
.method public whitelist asBinder()Landroid/os/IBinder;
    .registers 2

    iget-object v0, p0, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub$Proxy;->mRemote:Landroid/os/IBinder;

    return-object v0
.end method

.method public blacklist getInterfaceDescriptor()Ljava/lang/String;
    .registers 2

    const-string/jumbo v0, "com.samsung.android.bio.face.IFaceServiceReceiver"

    return-object v0
.end method

.method public blacklist onAcquired(JILjava/lang/String;)V
    .registers 10
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Landroid/os/RemoteException;
        }
    .end annotation

    invoke-static {}, Landroid/os/Parcel;->obtain()Landroid/os/Parcel;

    move-result-object v0

    :try_start_4
    const-string/jumbo v1, "com.samsung.android.bio.face.IFaceServiceReceiver"

    invoke-virtual {v0, v1}, Landroid/os/Parcel;->writeInterfaceToken(Ljava/lang/String;)V

    invoke-virtual {v0, p1, p2}, Landroid/os/Parcel;->writeLong(J)V

    invoke-virtual {v0, p3}, Landroid/os/Parcel;->writeInt(I)V

    invoke-virtual {v0, p4}, Landroid/os/Parcel;->writeString(Ljava/lang/String;)V

    iget-object v1, p0, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub$Proxy;->mRemote:Landroid/os/IBinder;

    const/4 v2, 0x2

    const/4 v3, 0x0

    const/4 v4, 0x1

    invoke-interface {v1, v2, v0, v3, v4}, Landroid/os/IBinder;->transact(ILandroid/os/Parcel;Landroid/os/Parcel;I)Z

    move-result v1

    if-nez v1, :cond_2f

    invoke-static {}, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub;->getDefaultImpl()Lcom/samsung/android/bio/face/IFaceServiceReceiver;

    move-result-object v2

    if-eqz v2, :cond_2f

    invoke-static {}, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub;->getDefaultImpl()Lcom/samsung/android/bio/face/IFaceServiceReceiver;

    move-result-object v2

    invoke-interface {v2, p1, p2, p3, p4}, Lcom/samsung/android/bio/face/IFaceServiceReceiver;->onAcquired(JILjava/lang/String;)V
    :try_end_2b
    .catchall {:try_start_4 .. :try_end_2b} :catchall_34

    invoke-virtual {v0}, Landroid/os/Parcel;->recycle()V

    return-void

    :cond_2f
    invoke-virtual {v0}, Landroid/os/Parcel;->recycle()V

    nop

    return-void

    :catchall_34
    move-exception v1

    invoke-virtual {v0}, Landroid/os/Parcel;->recycle()V

    throw v1
.end method

.method public blacklist onAuthenticationFailed(J)V
    .registers 8
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Landroid/os/RemoteException;
        }
    .end annotation

    invoke-static {}, Landroid/os/Parcel;->obtain()Landroid/os/Parcel;

    move-result-object v0

    :try_start_4
    const-string/jumbo v1, "com.samsung.android.bio.face.IFaceServiceReceiver"

    invoke-virtual {v0, v1}, Landroid/os/Parcel;->writeInterfaceToken(Ljava/lang/String;)V

    invoke-virtual {v0, p1, p2}, Landroid/os/Parcel;->writeLong(J)V

    iget-object v1, p0, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub$Proxy;->mRemote:Landroid/os/IBinder;

    const/4 v2, 0x4

    const/4 v3, 0x0

    const/4 v4, 0x1

    invoke-interface {v1, v2, v0, v3, v4}, Landroid/os/IBinder;->transact(ILandroid/os/Parcel;Landroid/os/Parcel;I)Z

    move-result v1

    if-nez v1, :cond_29

    invoke-static {}, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub;->getDefaultImpl()Lcom/samsung/android/bio/face/IFaceServiceReceiver;

    move-result-object v2

    if-eqz v2, :cond_29

    invoke-static {}, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub;->getDefaultImpl()Lcom/samsung/android/bio/face/IFaceServiceReceiver;

    move-result-object v2

    invoke-interface {v2, p1, p2}, Lcom/samsung/android/bio/face/IFaceServiceReceiver;->onAuthenticationFailed(J)V
    :try_end_25
    .catchall {:try_start_4 .. :try_end_25} :catchall_2e

    invoke-virtual {v0}, Landroid/os/Parcel;->recycle()V

    return-void

    :cond_29
    invoke-virtual {v0}, Landroid/os/Parcel;->recycle()V

    nop

    return-void

    :catchall_2e
    move-exception v1

    invoke-virtual {v0}, Landroid/os/Parcel;->recycle()V

    throw v1
.end method

.method public blacklist onAuthenticationSucceeded(JIZLcom/samsung/android/bio/face/SemBioFace;[B)V
    .registers 22
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Landroid/os/RemoteException;
        }
    .end annotation

    move-object/from16 v8, p5

    invoke-static {}, Landroid/os/Parcel;->obtain()Landroid/os/Parcel;

    move-result-object v9

    :try_start_6
    const-string/jumbo v0, "com.samsung.android.bio.face.IFaceServiceReceiver"

    invoke-virtual {v9, v0}, Landroid/os/Parcel;->writeInterfaceToken(Ljava/lang/String;)V
    :try_end_c
    .catchall {:try_start_6 .. :try_end_c} :catchall_67

    move-wide/from16 v10, p1

    :try_start_e
    invoke-virtual {v9, v10, v11}, Landroid/os/Parcel;->writeLong(J)V
    :try_end_11
    .catchall {:try_start_e .. :try_end_11} :catchall_64

    move/from16 v12, p3

    :try_start_13
    invoke-virtual {v9, v12}, Landroid/os/Parcel;->writeInt(I)V

    const/4 v0, 0x1

    const/4 v1, 0x0

    if-eqz p4, :cond_1c

    move v2, v0

    goto :goto_1d

    :cond_1c
    move v2, v1

    :goto_1d
    invoke-virtual {v9, v2}, Landroid/os/Parcel;->writeInt(I)V

    if-eqz v8, :cond_29

    invoke-virtual {v9, v0}, Landroid/os/Parcel;->writeInt(I)V

    invoke-virtual {v8, v9, v1}, Lcom/samsung/android/bio/face/SemBioFace;->writeToParcel(Landroid/os/Parcel;I)V

    goto :goto_2c

    :cond_29
    invoke-virtual {v9, v1}, Landroid/os/Parcel;->writeInt(I)V
    :try_end_2c
    .catchall {:try_start_13 .. :try_end_2c} :catchall_61

    :goto_2c
    move-object/from16 v13, p6

    :try_start_2e
    invoke-virtual {v9, v13}, Landroid/os/Parcel;->writeByteArray([B)V
    :try_end_31
    .catchall {:try_start_2e .. :try_end_31} :catchall_5e

    move-object v14, p0

    :try_start_32
    iget-object v1, v14, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub$Proxy;->mRemote:Landroid/os/IBinder;

    const/4 v2, 0x3

    const/4 v3, 0x0

    invoke-interface {v1, v2, v9, v3, v0}, Landroid/os/IBinder;->transact(ILandroid/os/Parcel;Landroid/os/Parcel;I)Z

    move-result v0

    if-nez v0, :cond_57

    invoke-static {}, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub;->getDefaultImpl()Lcom/samsung/android/bio/face/IFaceServiceReceiver;

    move-result-object v1

    if-eqz v1, :cond_57

    invoke-static {}, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub;->getDefaultImpl()Lcom/samsung/android/bio/face/IFaceServiceReceiver;

    move-result-object v1

    move-wide/from16 v2, p1

    move/from16 v4, p3

    move/from16 v5, p4

    move-object/from16 v6, p5

    move-object/from16 v7, p6

    invoke-interface/range {v1 .. v7}, Lcom/samsung/android/bio/face/IFaceServiceReceiver;->onAuthenticationSucceeded(JIZLcom/samsung/android/bio/face/SemBioFace;[B)V
    :try_end_53
    .catchall {:try_start_32 .. :try_end_53} :catchall_5c

    invoke-virtual {v9}, Landroid/os/Parcel;->recycle()V

    return-void

    :cond_57
    invoke-virtual {v9}, Landroid/os/Parcel;->recycle()V

    nop

    return-void

    :catchall_5c
    move-exception v0

    goto :goto_6f

    :catchall_5e
    move-exception v0

    move-object v14, p0

    goto :goto_6f

    :catchall_61
    move-exception v0

    move-object v14, p0

    goto :goto_6d

    :catchall_64
    move-exception v0

    move-object v14, p0

    goto :goto_6b

    :catchall_67
    move-exception v0

    move-object v14, p0

    move-wide/from16 v10, p1

    :goto_6b
    move/from16 v12, p3

    :goto_6d
    move-object/from16 v13, p6

    :goto_6f
    invoke-virtual {v9}, Landroid/os/Parcel;->recycle()V

    throw v0
.end method

.method public blacklist onEnrollResult(JIII)V
    .registers 15
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Landroid/os/RemoteException;
        }
    .end annotation

    invoke-static {}, Landroid/os/Parcel;->obtain()Landroid/os/Parcel;

    move-result-object v0

    :try_start_4
    const-string/jumbo v1, "com.samsung.android.bio.face.IFaceServiceReceiver"

    invoke-virtual {v0, v1}, Landroid/os/Parcel;->writeInterfaceToken(Ljava/lang/String;)V

    invoke-virtual {v0, p1, p2}, Landroid/os/Parcel;->writeLong(J)V

    invoke-virtual {v0, p3}, Landroid/os/Parcel;->writeInt(I)V

    invoke-virtual {v0, p4}, Landroid/os/Parcel;->writeInt(I)V

    invoke-virtual {v0, p5}, Landroid/os/Parcel;->writeInt(I)V

    iget-object v1, p0, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub$Proxy;->mRemote:Landroid/os/IBinder;

    const/4 v2, 0x0

    const/4 v3, 0x1

    invoke-interface {v1, v3, v0, v2, v3}, Landroid/os/IBinder;->transact(ILandroid/os/Parcel;Landroid/os/Parcel;I)Z

    move-result v1

    if-nez v1, :cond_35

    invoke-static {}, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub;->getDefaultImpl()Lcom/samsung/android/bio/face/IFaceServiceReceiver;

    move-result-object v2

    if-eqz v2, :cond_35

    invoke-static {}, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub;->getDefaultImpl()Lcom/samsung/android/bio/face/IFaceServiceReceiver;

    move-result-object v3

    move-wide v4, p1

    move v6, p3

    move v7, p4

    move v8, p5

    invoke-interface/range {v3 .. v8}, Lcom/samsung/android/bio/face/IFaceServiceReceiver;->onEnrollResult(JIII)V
    :try_end_31
    .catchall {:try_start_4 .. :try_end_31} :catchall_3a

    invoke-virtual {v0}, Landroid/os/Parcel;->recycle()V

    return-void

    :cond_35
    invoke-virtual {v0}, Landroid/os/Parcel;->recycle()V

    nop

    return-void

    :catchall_3a
    move-exception v1

    invoke-virtual {v0}, Landroid/os/Parcel;->recycle()V

    throw v1
.end method

.method public blacklist onError(JILjava/lang/String;)V
    .registers 10
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Landroid/os/RemoteException;
        }
    .end annotation

    invoke-static {}, Landroid/os/Parcel;->obtain()Landroid/os/Parcel;

    move-result-object v0

    :try_start_4
    const-string/jumbo v1, "com.samsung.android.bio.face.IFaceServiceReceiver"

    invoke-virtual {v0, v1}, Landroid/os/Parcel;->writeInterfaceToken(Ljava/lang/String;)V

    invoke-virtual {v0, p1, p2}, Landroid/os/Parcel;->writeLong(J)V

    invoke-virtual {v0, p3}, Landroid/os/Parcel;->writeInt(I)V

    invoke-virtual {v0, p4}, Landroid/os/Parcel;->writeString(Ljava/lang/String;)V

    iget-object v1, p0, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub$Proxy;->mRemote:Landroid/os/IBinder;

    const/4 v2, 0x5

    const/4 v3, 0x0

    const/4 v4, 0x1

    invoke-interface {v1, v2, v0, v3, v4}, Landroid/os/IBinder;->transact(ILandroid/os/Parcel;Landroid/os/Parcel;I)Z

    move-result v1

    if-nez v1, :cond_2f

    invoke-static {}, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub;->getDefaultImpl()Lcom/samsung/android/bio/face/IFaceServiceReceiver;

    move-result-object v2

    if-eqz v2, :cond_2f

    invoke-static {}, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub;->getDefaultImpl()Lcom/samsung/android/bio/face/IFaceServiceReceiver;

    move-result-object v2

    invoke-interface {v2, p1, p2, p3, p4}, Lcom/samsung/android/bio/face/IFaceServiceReceiver;->onError(JILjava/lang/String;)V
    :try_end_2b
    .catchall {:try_start_4 .. :try_end_2b} :catchall_34

    invoke-virtual {v0}, Landroid/os/Parcel;->recycle()V

    return-void

    :cond_2f
    invoke-virtual {v0}, Landroid/os/Parcel;->recycle()V

    nop

    return-void

    :catchall_34
    move-exception v1

    invoke-virtual {v0}, Landroid/os/Parcel;->recycle()V

    throw v1
.end method

.method public blacklist onRemoved(JII)V
    .registers 10
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Landroid/os/RemoteException;
        }
    .end annotation

    invoke-static {}, Landroid/os/Parcel;->obtain()Landroid/os/Parcel;

    move-result-object v0

    :try_start_4
    const-string/jumbo v1, "com.samsung.android.bio.face.IFaceServiceReceiver"

    invoke-virtual {v0, v1}, Landroid/os/Parcel;->writeInterfaceToken(Ljava/lang/String;)V

    invoke-virtual {v0, p1, p2}, Landroid/os/Parcel;->writeLong(J)V

    invoke-virtual {v0, p3}, Landroid/os/Parcel;->writeInt(I)V

    invoke-virtual {v0, p4}, Landroid/os/Parcel;->writeInt(I)V

    iget-object v1, p0, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub$Proxy;->mRemote:Landroid/os/IBinder;

    const/4 v2, 0x6

    const/4 v3, 0x0

    const/4 v4, 0x1

    invoke-interface {v1, v2, v0, v3, v4}, Landroid/os/IBinder;->transact(ILandroid/os/Parcel;Landroid/os/Parcel;I)Z

    move-result v1

    if-nez v1, :cond_2f

    invoke-static {}, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub;->getDefaultImpl()Lcom/samsung/android/bio/face/IFaceServiceReceiver;

    move-result-object v2

    if-eqz v2, :cond_2f

    invoke-static {}, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub;->getDefaultImpl()Lcom/samsung/android/bio/face/IFaceServiceReceiver;

    move-result-object v2

    invoke-interface {v2, p1, p2, p3, p4}, Lcom/samsung/android/bio/face/IFaceServiceReceiver;->onRemoved(JII)V
    :try_end_2b
    .catchall {:try_start_4 .. :try_end_2b} :catchall_34

    invoke-virtual {v0}, Landroid/os/Parcel;->recycle()V

    return-void

    :cond_2f
    invoke-virtual {v0}, Landroid/os/Parcel;->recycle()V

    nop

    return-void

    :catchall_34
    move-exception v1

    invoke-virtual {v0}, Landroid/os/Parcel;->recycle()V

    throw v1
.end method

.method public blacklist onStatusUpdate(ILjava/lang/String;)V
    .registers 8
    .annotation system Ldalvik/annotation/Throws;
        value = {
            Landroid/os/RemoteException;
        }
    .end annotation

    invoke-static {}, Landroid/os/Parcel;->obtain()Landroid/os/Parcel;

    move-result-object v0

    :try_start_4
    const-string/jumbo v1, "com.samsung.android.bio.face.IFaceServiceReceiver"

    invoke-virtual {v0, v1}, Landroid/os/Parcel;->writeInterfaceToken(Ljava/lang/String;)V

    invoke-virtual {v0, p1}, Landroid/os/Parcel;->writeInt(I)V

    invoke-virtual {v0, p2}, Landroid/os/Parcel;->writeString(Ljava/lang/String;)V

    iget-object v1, p0, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub$Proxy;->mRemote:Landroid/os/IBinder;

    const/4 v2, 0x7

    const/4 v3, 0x0

    const/4 v4, 0x1

    invoke-interface {v1, v2, v0, v3, v4}, Landroid/os/IBinder;->transact(ILandroid/os/Parcel;Landroid/os/Parcel;I)Z

    move-result v1

    if-nez v1, :cond_2c

    invoke-static {}, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub;->getDefaultImpl()Lcom/samsung/android/bio/face/IFaceServiceReceiver;

    move-result-object v2

    if-eqz v2, :cond_2c

    invoke-static {}, Lcom/samsung/android/bio/face/IFaceServiceReceiver$Stub;->getDefaultImpl()Lcom/samsung/android/bio/face/IFaceServiceReceiver;

    move-result-object v2

    invoke-interface {v2, p1, p2}, Lcom/samsung/android/bio/face/IFaceServiceReceiver;->onStatusUpdate(ILjava/lang/String;)V
    :try_end_28
    .catchall {:try_start_4 .. :try_end_28} :catchall_31

    invoke-virtual {v0}, Landroid/os/Parcel;->recycle()V

    return-void

    :cond_2c
    invoke-virtual {v0}, Landroid/os/Parcel;->recycle()V

    nop

    return-void

    :catchall_31
    move-exception v1

    invoke-virtual {v0}, Landroid/os/Parcel;->recycle()V

    throw v1
.end method
