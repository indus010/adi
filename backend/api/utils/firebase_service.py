"""
Firebase Service Module for SoulSupport

This module provides Firebase integration for:
- Push Notifications (FCM)
- Real-time Database (Firestore)
- Cloud Storage
- Authentication

Author: SoulSupport Team
"""

import os
import json
import logging
from pathlib import Path
from typing import Optional, Dict, Any, List
from datetime import datetime

import firebase_admin
from firebase_admin import credentials, messaging, firestore, storage, auth
from django.conf import settings

logger = logging.getLogger(__name__)


class FirebaseService:
    """
    Singleton service for Firebase operations
    """
    _instance = None
    _initialized = False

    def __new__(cls):
        if cls._instance is None:
            cls._instance = super(FirebaseService, cls).__new__(cls)
        return cls._instance

    def __init__(self):
        """Initialize Firebase Admin SDK"""
        if not self._initialized:
            self._initialize_firebase()
            self._initialized = True

    def _initialize_firebase(self):
        """Initialize Firebase with service account credentials"""
        try:
            # Check if already initialized
            if firebase_admin._apps:
                logger.info("Firebase already initialized")
                return

            # Get credentials path from environment or settings
            creds_path = os.getenv('FIREBASE_CREDENTIALS_PATH', 'firebase-service-account.json')
            
            # Try absolute path first, then relative to BASE_DIR
            if not os.path.isabs(creds_path):
                creds_path = os.path.join(settings.BASE_DIR, creds_path)

            if not os.path.exists(creds_path):
                logger.warning(f"Firebase credentials not found at {creds_path}")
                logger.warning("Firebase features will be disabled. See FIREBASE_SETUP.md for setup instructions.")
                return

            # Initialize Firebase
            cred = credentials.Certificate(creds_path)
            
            firebase_config = {
                'credential': cred,
            }
            
            # Add optional configurations
            database_url = os.getenv('FIREBASE_DATABASE_URL')
            if database_url:
                firebase_config['databaseURL'] = database_url
                
            storage_bucket = os.getenv('FIREBASE_STORAGE_BUCKET')
            if storage_bucket:
                firebase_config['storageBucket'] = storage_bucket

            firebase_admin.initialize_app(**firebase_config)
            logger.info("[OK] Firebase initialized successfully")

        except Exception as e:
            logger.error(f"❌ Failed to initialize Firebase: {str(e)}")
            logger.warning("Firebase features will be disabled")

    @property
    def is_available(self) -> bool:
        """Check if Firebase is available"""
        return bool(firebase_admin._apps)

    # ==========================================
    # PUSH NOTIFICATIONS (FCM)
    # ==========================================

    def send_push_notification(
        self,
        fcm_token: str,
        title: str,
        body: str,
        data: Optional[Dict[str, str]] = None,
        image_url: Optional[str] = None,
        sound: str = "default",
        badge: Optional[int] = None,
    ) -> bool:
        """
        Send push notification to a single device

        Args:
            fcm_token: Firebase Cloud Messaging token
            title: Notification title
            body: Notification body
            data: Additional data payload
            image_url: Optional image URL
            sound: Notification sound (default: "default")
            badge: Badge count for iOS

        Returns:
            bool: True if sent successfully
        """
        if not self.is_available:
            logger.warning("Firebase not available, skipping push notification")
            return False

        try:
            # Build notification
            notification = messaging.Notification(
                title=title,
                body=body,
                image=image_url
            )

            # Build Android config
            android_config = messaging.AndroidConfig(
                priority='high',
                notification=messaging.AndroidNotification(
                    sound=sound,
                    channel_id='default',
                    priority='high',
                )
            )

            # Build iOS config
            apns_config = messaging.APNSConfig(
                payload=messaging.APNSPayload(
                    aps=messaging.Aps(
                        sound=sound,
                        badge=badge,
                        content_available=True,
                    )
                )
            )

            # Create message
            message = messaging.Message(
                notification=notification,
                data=data or {},
                token=fcm_token,
                android=android_config,
                apns=apns_config,
            )

            # Send message
            response = messaging.send(message)
            logger.info(f"✅ Push notification sent: {response}")
            return True

        except Exception as e:
            logger.error(f"❌ Failed to send push notification: {str(e)}")
            return False

    def send_multicast_notification(
        self,
        fcm_tokens: List[str],
        title: str,
        body: str,
        data: Optional[Dict[str, str]] = None,
    ) -> Dict[str, Any]:
        """
        Send push notification to multiple devices

        Args:
            fcm_tokens: List of FCM tokens
            title: Notification title
            body: Notification body
            data: Additional data payload

        Returns:
            dict: Response with success and failure counts
        """
        if not self.is_available:
            logger.warning("Firebase not available, skipping multicast notification")
            return {"success_count": 0, "failure_count": len(fcm_tokens)}

        try:
            # Build notification
            notification = messaging.Notification(title=title, body=body)

            # Create multicast message
            message = messaging.MulticastMessage(
                notification=notification,
                data=data or {},
                tokens=fcm_tokens,
            )

            # Send multicast
            response = messaging.send_multicast(message)
            
            logger.info(
                f"✅ Multicast sent: {response.success_count} success, "
                f"{response.failure_count} failures"
            )

            return {
                "success_count": response.success_count,
                "failure_count": response.failure_count,
                "responses": response.responses,
            }

        except Exception as e:
            logger.error(f"❌ Failed to send multicast notification: {str(e)}")
            return {"success_count": 0, "failure_count": len(fcm_tokens)}

    def send_to_topic(
        self,
        topic: str,
        title: str,
        body: str,
        data: Optional[Dict[str, str]] = None,
    ) -> bool:
        """
        Send notification to a topic (e.g., all users, all counsellors)

        Args:
            topic: Topic name (e.g., "all_users", "counsellors")
            title: Notification title
            body: Notification body
            data: Additional data payload

        Returns:
            bool: True if sent successfully
        """
        if not self.is_available:
            logger.warning("Firebase not available, skipping topic notification")
            return False

        try:
            notification = messaging.Notification(title=title, body=body)
            message = messaging.Message(
                notification=notification,
                data=data or {},
                topic=topic,
            )

            response = messaging.send(message)
            logger.info(f"✅ Topic notification sent to '{topic}': {response}")
            return True

        except Exception as e:
            logger.error(f"❌ Failed to send topic notification: {str(e)}")
            return False

    # ==========================================
    # FIRESTORE (Real-time Database)
    # ==========================================

    def get_firestore_client(self):
        """Get Firestore client"""
        if not self.is_available:
            raise Exception("Firebase not initialized")
        return firestore.client()

    def create_document(
        self,
        collection: str,
        document_id: Optional[str] = None,
        data: Dict[str, Any] = None,
    ) -> Optional[str]:
        """
        Create a document in Firestore

        Args:
            collection: Collection name
            document_id: Optional document ID (auto-generated if None)
            data: Document data

        Returns:
            str: Document ID if successful
        """
        if not self.is_available:
            logger.warning("Firebase not available, skipping Firestore operation")
            return None

        try:
            db = self.get_firestore_client()
            
            # Add timestamp
            data = data or {}
            data['created_at'] = firestore.SERVER_TIMESTAMP
            data['updated_at'] = firestore.SERVER_TIMESTAMP

            if document_id:
                db.collection(collection).document(document_id).set(data)
                logger.info(f"✅ Document created: {collection}/{document_id}")
                return document_id
            else:
                doc_ref = db.collection(collection).add(data)
                logger.info(f"✅ Document created: {collection}/{doc_ref[1].id}")
                return doc_ref[1].id

        except Exception as e:
            logger.error(f"❌ Failed to create document: {str(e)}")
            return None

    def update_document(
        self,
        collection: str,
        document_id: str,
        data: Dict[str, Any],
    ) -> bool:
        """
        Update a document in Firestore

        Args:
            collection: Collection name
            document_id: Document ID
            data: Data to update

        Returns:
            bool: True if successful
        """
        if not self.is_available:
            logger.warning("Firebase not available, skipping Firestore operation")
            return False

        try:
            db = self.get_firestore_client()
            
            # Add update timestamp
            data['updated_at'] = firestore.SERVER_TIMESTAMP
            
            db.collection(collection).document(document_id).update(data)
            logger.info(f"✅ Document updated: {collection}/{document_id}")
            return True

        except Exception as e:
            logger.error(f"❌ Failed to update document: {str(e)}")
            return False

    def get_document(
        self,
        collection: str,
        document_id: str,
    ) -> Optional[Dict[str, Any]]:
        """
        Get a document from Firestore

        Args:
            collection: Collection name
            document_id: Document ID

        Returns:
            dict: Document data if found
        """
        if not self.is_available:
            logger.warning("Firebase not available, skipping Firestore operation")
            return None

        try:
            db = self.get_firestore_client()
            doc = db.collection(collection).document(document_id).get()
            
            if doc.exists:
                return doc.to_dict()
            return None

        except Exception as e:
            logger.error(f"❌ Failed to get document: {str(e)}")
            return None

    def delete_document(
        self,
        collection: str,
        document_id: str,
    ) -> bool:
        """
        Delete a document from Firestore

        Args:
            collection: Collection name
            document_id: Document ID

        Returns:
            bool: True if successful
        """
        if not self.is_available:
            logger.warning("Firebase not available, skipping Firestore operation")
            return False

        try:
            db = self.get_firestore_client()
            db.collection(collection).document(document_id).delete()
            logger.info(f"✅ Document deleted: {collection}/{document_id}")
            return True

        except Exception as e:
            logger.error(f"❌ Failed to delete document: {str(e)}")
            return False

    # ==========================================
    # CLOUD STORAGE
    # ==========================================

    def upload_file(
        self,
        local_path: str,
        destination_path: str,
        content_type: Optional[str] = None,
    ) -> Optional[str]:
        """
        Upload file to Firebase Storage

        Args:
            local_path: Local file path
            destination_path: Destination path in storage
            content_type: MIME type (auto-detected if None)

        Returns:
            str: Public URL if successful
        """
        if not self.is_available:
            logger.warning("Firebase not available, skipping storage operation")
            return None

        try:
            bucket = storage.bucket()
            blob = bucket.blob(destination_path)
            
            blob.upload_from_filename(
                local_path,
                content_type=content_type,
            )
            
            # Make public (optional - adjust based on security needs)
            blob.make_public()
            
            logger.info(f"✅ File uploaded: {destination_path}")
            return blob.public_url

        except Exception as e:
            logger.error(f"❌ Failed to upload file: {str(e)}")
            return None

    def download_file(
        self,
        source_path: str,
        destination_path: str,
    ) -> bool:
        """
        Download file from Firebase Storage

        Args:
            source_path: Source path in storage
            destination_path: Local destination path

        Returns:
            bool: True if successful
        """
        if not self.is_available:
            logger.warning("Firebase not available, skipping storage operation")
            return False

        try:
            bucket = storage.bucket()
            blob = bucket.blob(source_path)
            blob.download_to_filename(destination_path)
            
            logger.info(f"✅ File downloaded: {source_path}")
            return True

        except Exception as e:
            logger.error(f"❌ Failed to download file: {str(e)}")
            return False

    def delete_file(self, file_path: str) -> bool:
        """
        Delete file from Firebase Storage

        Args:
            file_path: File path in storage

        Returns:
            bool: True if successful
        """
        if not self.is_available:
            logger.warning("Firebase not available, skipping storage operation")
            return False

        try:
            bucket = storage.bucket()
            blob = bucket.blob(file_path)
            blob.delete()
            
            logger.info(f"✅ File deleted: {file_path}")
            return True

        except Exception as e:
            logger.error(f"❌ Failed to delete file: {str(e)}")
            return False

    # ==========================================
    # AUTHENTICATION
    # ==========================================

    def verify_id_token(self, id_token: str) -> Optional[Dict[str, Any]]:
        """
        Verify Firebase ID token

        Args:
            id_token: Firebase ID token

        Returns:
            dict: Decoded token if valid
        """
        if not self.is_available:
            logger.warning("Firebase not available, skipping token verification")
            return None

        try:
            decoded_token = auth.verify_id_token(id_token)
            return decoded_token

        except Exception as e:
            logger.error(f"❌ Failed to verify ID token: {str(e)}")
            return None

    def create_custom_token(self, uid: str, claims: Optional[Dict[str, Any]] = None) -> Optional[str]:
        """
        Create custom Firebase token

        Args:
            uid: User ID
            claims: Optional custom claims

        Returns:
            str: Custom token if successful
        """
        if not self.is_available:
            logger.warning("Firebase not available, skipping token creation")
            return None

        try:
            custom_token = auth.create_custom_token(uid, claims)
            return custom_token.decode('utf-8')

        except Exception as e:
            logger.error(f"❌ Failed to create custom token: {str(e)}")
            return None


# ==========================================
# CONVENIENCE FUNCTIONS
# ==========================================

# Singleton instance
_firebase_service = None

def get_firebase_service() -> FirebaseService:
    """Get Firebase service singleton instance"""
    global _firebase_service
    if _firebase_service is None:
        _firebase_service = FirebaseService()
    return _firebase_service


# Shortcut functions for common operations
def send_push_notification(user_id: int, title: str, body: str, data: Optional[Dict[str, str]] = None) -> bool:
    """
    Send push notification to user
    
    Note: Requires user to have FCM token stored in database
    """
    from api.models import User
    
    try:
        user = User.objects.get(id=user_id)
        if not hasattr(user, 'fcm_token') or not user.fcm_token:
            logger.warning(f"User {user_id} has no FCM token")
            return False
            
        service = get_firebase_service()
        return service.send_push_notification(
            fcm_token=user.fcm_token,
            title=title,
            body=body,
            data=data,
        )
    except Exception as e:
        logger.error(f"Failed to send push notification to user {user_id}: {str(e)}")
        return False


def test_firebase_connection() -> bool:
    """Test Firebase connection"""
    service = get_firebase_service()
    
    if not service.is_available:
        print("❌ Firebase is not available")
        print("Please check FIREBASE_SETUP.md for setup instructions")
        return False
    
    print("✅ Firebase is initialized and ready")
    
    # Test Firestore
    try:
        db = service.get_firestore_client()
        print("✅ Firestore connection successful")
    except Exception as e:
        print(f"❌ Firestore connection failed: {str(e)}")
    
    return True


if __name__ == "__main__":
    # Test Firebase connection
    test_firebase_connection()
