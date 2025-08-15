module huy_addr::marketplace {

    use std::signer::address_of;
    use std::object::{
        Object,
        ObjectCore,
        DeleteRef,
        ExtendRef,
        create_named_object,
        generate_extend_ref,
        generate_delete_ref,
        generate_signer_for_extending,
        create_object_address,
        transfer,
        object_address,
        delete
    };
    use std::coin;

    const MARKETPLACE_SEED: vector<u8> = b"Marketplace Seed";
    /// Error if sell price is not equal to buy price
    const EINVALID_PRICE: u64 = 0;
    struct Listing has key {
        nft_object: Object<ObjectCore>,
        seller: address,
        price: u64,
        delete_ref: DeleteRef
    }

    struct ObjectController has key {
        app_extend_ref: ExtendRef
    }

    struct Sellers has key {
        sellers: vector<address>
    }

    fun init_module(account: &signer) {
        let constructor_ref = create_named_object(account, MARKETPLACE_SEED);
        let extend_ref = generate_extend_ref(&constructor_ref);
        let app_signer = generate_signer_for_extending(&extend_ref);
        let sellers = vector<address>[];
        move_to(&app_signer, ObjectController { app_extend_ref: extend_ref });
        move_to(&app_signer, sellers);
    }

    public fun list_item(
        nft_object: Object<ObjectCore>, seller: &signer, price: u64
    ) acquires ObjectController, Sellers {
        let app_signer = get_app_signer();
        let constructor_ref = create_named_object(&app_signer, MARKETPLACE_SEED);
        let delete_ref = generate_delete_ref(&constructor_ref);
        let new_listing = Listing {
            nft_object,
            seller: address_of(seller),
            price,
            delete_ref
        };
        let sellers_vector = borrow_global_mut<Sellers>(address_of(&app_signer)).sellers;
        if (sellers_vector.contains(&address_of(seller)))
            sellers_vector.push_back(address_of(seller));
        transfer(seller, nft_object, address_of(&app_signer));
        move_to(&app_signer, new_listing);
    }

    public fun purchase<CoinType>(
        buyer: &signer, nft_object: Object<ObjectCore>, price: u64
    ) acquires Listing, ObjectController {
        let app_signer = get_app_signer();
        // let constructor_ref = create_named_object(&app_signer, MARKETPLACE_SEED);
        let object_address = object_address<ObjectCore>(&nft_object);
        let Listing { nft_object: _nft_object, seller: _seller, price: _price, delete_ref: _delete_ref } =
            move_from<Listing>(object_address);
        assert!(price==_price, EINVALID_PRICE);
        transfer(&app_signer, nft_object, address_of(buyer));
        coin::transfer(buyer, _seller, price);
        delete(_delete_ref);
    }

    #[view]
    public fun get_app_signer(): signer acquires ObjectController {
        let app_address = create_object_address(&@huy_addr, MARKETPLACE_SEED);
        // let constructor_ref = create_named_object()
        let ref = borrow_global_mut<ObjectController>(app_address);
        generate_signer_for_extending(&ref.app_extend_ref)
    }
}

